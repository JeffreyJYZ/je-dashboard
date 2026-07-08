pub mod cache {
    use serde::{Deserialize, Serialize};
    use std::collections::HashMap;
    use std::fs;
    use std::io;
    use std::path::{Path, PathBuf};
    use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

    /// TTL-based cache with in-memory + JSON disk persistence.
    pub struct Cache {
        path: PathBuf,
        memory: HashMap<String, CacheEntry>,
        default_ttl: Duration,
    }

    #[derive(Debug, Clone, Serialize, Deserialize)]
    struct CacheEntry {
        value: serde_json::Value,
        expires_at: u64,
    }

    #[derive(Debug, Clone, Serialize, Deserialize)]
    struct DiskCache {
        entries: HashMap<String, CacheEntry>,
    }

    #[derive(Debug, thiserror::Error)]
    pub enum CacheError {
        #[error("io error: {0}")]
        Io(#[from] io::Error),
        #[error("serialization error: {0}")]
        Serde(#[from] serde_json::Error),
    }

    impl Cache {
        /// Create or open a cache at the given path.
        pub fn new(path: PathBuf, default_ttl_secs: u64) -> Result<Self, CacheError> {
            if let Some(parent) = path.parent() {
                fs::create_dir_all(parent)?;
            }
            let memory = Self::load_disk(&path).unwrap_or_default();
            Ok(Self {
                path,
                memory,
                default_ttl: Duration::from_secs(default_ttl_secs),
            })
        }

        /// Get a cached value if it exists and hasn't expired.
        pub fn get(&self, key: &str) -> Option<&serde_json::Value> {
            self.memory.get(key).and_then(|entry| {
                let now = SystemTime::now()
                    .duration_since(UNIX_EPOCH)
                    .unwrap_or_default()
                    .as_secs();
                if now < entry.expires_at {
                    Some(&entry.value)
                } else {
                    None
                }
            })
        }

        /// Get a cached value with explicit key and deserialize it.
        pub fn get_typed<T: serde::de::DeserializeOwned>(&self, key: &str) -> Option<T> {
            self.get(key)
                .and_then(|v| serde_json::from_value(v.clone()).ok())
        }

        /// Set a value with the default TTL.
        pub fn set(&mut self, key: &str, value: serde_json::Value) -> Result<(), CacheError> {
            self.set_with_ttl(key, value, self.default_ttl)
        }

        /// Set a value with an explicit TTL.
        pub fn set_with_ttl(
            &mut self,
            key: &str,
            value: serde_json::Value,
            ttl: Duration,
        ) -> Result<(), CacheError> {
            let expires_at = SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .unwrap_or_default()
                .as_secs()
                + ttl.as_secs();
            self.memory
                .insert(key.to_string(), CacheEntry { value, expires_at });
            self.persist()
        }

        /// Get or compute: returns cached value if valid, otherwise runs f and caches.
        pub fn get_or_compute<F>(
            &mut self,
            key: &str,
            producer: F,
        ) -> Result<serde_json::Value, CacheError>
        where
            F: FnOnce() -> serde_json::Value,
        {
            if let Some(_cached) = self.get(key) {
                return Ok(self.memory[key].value.clone());
            }
            let value = producer();
            if !value.is_null() {
                self.set(key, value.clone())?;
            }
            Ok(value)
        }

        /// Clear all cached entries.
        pub fn clear(&mut self) -> Result<(), CacheError> {
            self.memory.clear();
            if self.path.exists() {
                fs::remove_file(&self.path)?;
            }
            Ok(())
        }

        /// Return the cache file path.
        pub fn path(&self) -> &Path {
            &self.path
        }

        /// The number of cached entries (including expired).
        pub fn len(&self) -> usize {
            self.memory.len()
        }

        /// Whether the cache is empty.
        pub fn is_empty(&self) -> bool {
            self.memory.is_empty()
        }

        fn load_disk(path: &Path) -> Result<HashMap<String, CacheEntry>, CacheError> {
            if !path.exists() {
                return Ok(HashMap::new());
            }
            let data = fs::read_to_string(path)?;
            if data.trim().is_empty() {
                return Ok(HashMap::new());
            }
            let disk: DiskCache = serde_json::from_str(&data)
                .map_err(|e| {
                    tracing::warn!("corrupt cache file at {}: {e}, rebuilding", path.display());
                    CacheError::Serde(e)
                })
                .unwrap_or_else(|_| DiskCache {
                    entries: HashMap::new(),
                });
            Ok(disk.entries)
        }

        fn persist(&self) -> Result<(), CacheError> {
            let disk = DiskCache {
                entries: self.memory.clone(),
            };
            let json = serde_json::to_string_pretty(&disk)?;
            let tmp = self.path.with_extension("tmp");
            fs::write(&tmp, &json)?;
            fs::rename(&tmp, &self.path)?;
            Ok(())
        }
    }

    /// Return the default cache directory.
    pub fn default_cache_dir() -> PathBuf {
        directories::ProjectDirs::from("com", "jedashboard", "JEDashboard")
            .map(|d| d.cache_dir().to_path_buf())
            .unwrap_or_else(|| {
                let mut p = dirs_fallback();
                p.push(".cache");
                p.push("jedashboard");
                p
            })
    }

    fn dirs_fallback() -> PathBuf {
        std::env::var("LOCALAPPDATA")
            .or_else(|_| std::env::var("XDG_CACHE_HOME"))
            .unwrap_or_else(|_| {
                std::env::var("HOME")
                    .map(|h| {
                        let mut p = PathBuf::from(h);
                        p.push(".local");
                        p.push("share");
                        p.to_string_lossy().to_string()
                    })
                    .unwrap_or_else(|_| ".".to_string())
            })
            .into()
    }

    #[cfg(test)]
    mod tests {
        use super::*;
        use tempfile::TempDir;

        #[test]
        fn cache_set_and_get() {
            let dir = TempDir::new().unwrap();
            let path = dir.path().join("test.json");
            let mut cache = Cache::new(path, 60).unwrap();
            cache.set("key", serde_json::json!("value")).unwrap();
            assert_eq!(cache.get("key").unwrap(), &serde_json::json!("value"));
        }

        #[test]
        fn cache_ttl_expiry() {
            let dir = TempDir::new().unwrap();
            let path = dir.path().join("expiry.json");
            let mut cache = Cache::new(path, 60).unwrap();
            cache
                .set_with_ttl("key", serde_json::json!(42), Duration::from_secs(0))
                .unwrap();
            assert!(cache.get("key").is_none());
        }

        #[test]
        fn cache_get_or_compute() {
            let dir = TempDir::new().unwrap();
            let path = dir.path().join("compute.json");
            let mut cache = Cache::new(path, 60).unwrap();
            let val = cache
                .get_or_compute("a", || serde_json::json!("computed"))
                .unwrap();
            assert_eq!(val, serde_json::json!("computed"));
            let val2 = cache
                .get_or_compute("a", || serde_json::json!("should_not_run"))
                .unwrap();
            assert_eq!(val2, serde_json::json!("computed"));
        }

        #[test]
        fn cache_clear() {
            let dir = TempDir::new().unwrap();
            let path = dir.path().join("clear.json");
            let path_clone = path.clone();
            let mut cache = Cache::new(path, 60).unwrap();
            cache.set("x", serde_json::json!(1)).unwrap();
            assert_eq!(cache.len(), 1);
            cache.clear().unwrap();
            assert!(cache.is_empty());
            assert!(!path_clone.exists());
        }
    }
}
