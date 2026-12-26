use tns_server::health_report;

fn main() {
    let report = health_report();
    println!(
        "{}",
        serde_json::to_string_pretty(&report).expect("health report serializes")
    );
}
