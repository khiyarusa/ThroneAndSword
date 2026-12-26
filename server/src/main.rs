use std::path::PathBuf;
use tns_server::{health_report, run_demo};

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    if args.first().map(String::as_str) == Some("demo") {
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
        return;
    }
    let report = health_report();
    println!(
        "{}",
        serde_json::to_string_pretty(&report).expect("health report serializes")
    );
}
