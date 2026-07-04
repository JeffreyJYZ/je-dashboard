use serde_json::Value;
use std::collections::HashMap;

/// Deep merge `overlay` into `base` recursively.
/// Overlay values replace base values. Nested objects are merged.
pub fn deep_merge(base: &mut Value, overlay: &Value) {
    match (base, overlay) {
        (Value::Object(base_map), Value::Object(overlay_map)) => {
            for (key, overlay_val) in overlay_map {
                match base_map.get_mut(key) {
                    Some(Value::Object(_)) if overlay_val.is_object() => {
                        deep_merge(base_map.get_mut(key).unwrap(), overlay_val);
                    }
                    Some(v) => *v = overlay_val.clone(),
                    None => {
                        base_map.insert(key.clone(), overlay_val.clone());
                    }
                }
            }
        }
        _ => {}
    }
}

/// Deep merge two `HashMap<String, Value>` instances.
#[allow(dead_code)]
pub fn deep_merge_map(base: &mut HashMap<String, Value>, overlay: &HashMap<String, Value>) {
    for (key, overlay_val) in overlay {
        match (base.get_mut(key), overlay_val) {
            (Some(Value::Object(_)), Value::Object(_)) => {}
            (Some(v), _) => *v = overlay_val.clone(),
            (None, _) => {
                base.insert(key.clone(), overlay_val.clone());
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    #[test]
    fn top_level_override() {
        let mut base = json!({"a": 1, "b": 2});
        let overlay = json!({"b": 42});
        deep_merge(&mut base, &overlay);
        assert_eq!(base["b"], 42);
        assert_eq!(base["a"], 1);
    }

    #[test]
    fn nested_merge() {
        let mut base = json!({"outer": {"x": 1, "y": 2}});
        let overlay = json!({"outer": {"y": 99, "z": 3}});
        deep_merge(&mut base, &overlay);
        assert_eq!(base["outer"]["x"], 1);
        assert_eq!(base["outer"]["y"], 99);
        assert_eq!(base["outer"]["z"], 3);
    }

    #[test]
    fn deep_merge_preserves_unrelated_keys() {
        let mut base = json!({"keep": "me", "nested": {"a": 1}});
        let overlay = json!({"nested": {"b": 2}});
        deep_merge(&mut base, &overlay);
        assert_eq!(base["keep"], "me");
        assert_eq!(base["nested"]["a"], 1);
        assert_eq!(base["nested"]["b"], 2);
    }
}
