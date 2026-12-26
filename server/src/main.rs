use std::path::PathBuf;
use tns_server::{health_report, open_store, run_demo, run_map_demo, start_server, ServerConfig};

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match args.first().map(String::as_str) {
        Some("demo") => {
            let mut out = PathBuf::from("sim_demo.json");
            let mut ticks: u64 = 40;
            for arg in &args[1..] {
                if let Some(value) = arg.strip_prefix("--out=") {
                    out = PathBuf::from(value);
                } else if let Some(value) = arg.strip_prefix("--ticks=") {
                    match value.parse::<u64>() {
                        Ok(parsed) => ticks = parsed,
                        Err(_) => {
                            eprintln!("invalid --ticks value: {value}");
                            std::process::exit(2);
                        }
                    }
                }
            }
            match run_demo(ticks) {
                Ok(snapshot) => match std::fs::write(
                    &out,
                    serde_json::to_string_pretty(&snapshot).unwrap_or_default(),
                ) {
                    Ok(()) => {
                        println!(
                            "demo snapshot written to {} (tick {}, hash {})",
                            out.display(),
                            snapshot.tick,
                            snapshot.state_hash
                        );
                    }
                    Err(err) => {
                        eprintln!("failed to write {}: {err}", out.display());
                        std::process::exit(1);
                    }
                },
                Err(err) => {
                    eprintln!("demo failed: {err}");
                    std::process::exit(1);
                }
            }
        }
        Some("map-demo") => {
            let mut out = PathBuf::from("map_demo.json");
            for arg in &args[1..] {
                if let Some(value) = arg.strip_prefix("--out=") {
                    out = PathBuf::from(value);
                }
            }
            let snapshot = run_map_demo();
            match std::fs::write(
                &out,
                serde_json::to_string_pretty(&snapshot).unwrap_or_default(),
            ) {
                Ok(()) => {
                    println!(
                        "map snapshot written to {} ({}x{}, seed {}, hash {})",
                        out.display(),
                        snapshot.width,
                        snapshot.height,
                        snapshot.seed,
                        tns_shared::splitmix64(snapshot.seed)
                    );
                }
                Err(err) => {
                    eprintln!("failed to write {}: {err}", out.display());
                    std::process::exit(1);
                }
            }
        }
        Some("serve") => {
            let mut bind = "127.0.0.1:7777".to_owned();
            let mut db = "tns-dev.sqlite".to_owned();
            let mut config = ServerConfig::default();
            for arg in &args[1..] {
                if let Some(value) = arg.strip_prefix("--bind=") {
                    bind = value.to_owned();
                } else if let Some(value) = arg.strip_prefix("--db=") {
                    db = value.to_owned();
                } else if let Some(value) = arg.strip_prefix("--tick-ms=") {
                    config.tick_ms = value.parse().unwrap_or(config.tick_ms);
                } else if let Some(value) = arg.strip_prefix("--rate-cap=") {
                    config.rate_capacity = value.parse().unwrap_or(config.rate_capacity);
                } else if let Some(value) = arg.strip_prefix("--rate-refill=") {
                    config.rate_refill_per_sec =
                        value.parse().unwrap_or(config.rate_refill_per_sec);
                }
            }
            let store = match open_store(&db) {
                Ok(store) => store,
                Err(err) => {
                    eprintln!("failed to open store {db}: {err}");
                    std::process::exit(1);
                }
            };
            match start_server(store, &bind, config) {
                Ok(server) => {
                    println!("TNS_SERVER_READY addr={} db={} protocol=1", server.addr, db);
                    loop {
                        std::thread::park();
                    }
                }
                Err(err) => {
                    eprintln!("failed to start server: {err}");
                    std::process::exit(1);
                }
            }
        }
        _ => {
            let report = health_report();
            println!(
                "{}",
                serde_json::to_string_pretty(&report).expect("health report serializes")
            );
        }
    }
}
