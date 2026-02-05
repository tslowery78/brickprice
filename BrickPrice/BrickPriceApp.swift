import SwiftUI

@main
struct BrickPriceApp: App {
    @StateObject private var minifigManager = MinifigManager()
    
    var body: some Scene {
        WindowGroup {
            BrickPriceContentView()
                .environmentObject(minifigManager)
        }
    }
}
