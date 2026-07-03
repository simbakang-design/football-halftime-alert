import HalftimeAlertKit

@main
struct HalftimeAlertKitTestRunner {
    static func main() {
        precondition(HalftimeAlertKit.version == "0.1.0")
        print("HalftimeAlertKit smoke test passed")
    }
}
