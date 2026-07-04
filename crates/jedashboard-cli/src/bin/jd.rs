#[tokio::main]
async fn main() -> anyhow::Result<()> {
    jedashboard_cli::runner::run().await
}
