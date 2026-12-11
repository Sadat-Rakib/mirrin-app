//! Location of historical provider transcripts.

use std::path::PathBuf;

pub fn root() -> PathBuf {
    let data = std::env::var_os("MIRRIN_DATA_DIR")
        .filter(|value| !value.is_empty())
        .map(PathBuf::from)
        .or_else(|| {
            let dirs = directories::BaseDirs::new()?;
            Some(if cfg!(target_os = "macos") {
                dirs.home_dir().join("Library/Application Support/Mirrin")
            } else if cfg!(windows) {
                dirs.data_local_dir().join("Mirrin")
            } else {
                dirs.data_local_dir().join("mirrin")
            })
        })
        .unwrap_or_else(|| PathBuf::from(".mirrin"));
    std::path::absolute(data.join("provider")).expect("resolve Mirrin provider data directory")
}

pub fn agent_dir() -> PathBuf {
    root().join("agent")
}
