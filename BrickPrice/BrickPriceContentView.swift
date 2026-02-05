import SwiftUI
import PhotosUI

struct BrickPriceContentView: View {
    @EnvironmentObject var minifigManager: MinifigManager
    @State private var selectedItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showVault = false
    @State private var animateLogo = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // LEGO-inspired gradient
                LinearGradient(
                    colors: [Color(hex: "0d1b2a"), Color(hex: "1b263b")],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    headerView
                        .padding(.top, 8)
                    
                    Spacer()
                    
                    // Main content
                    if let result = minifigManager.currentResult {
                        MinifigResultCard(result: result)
                            .transition(.asymmetric(
                                insertion: .scale.combined(with: .opacity),
                                removal: .opacity
                            ))
                    } else if minifigManager.isScanning {
                        scanningView
                    } else {
                        emptyStateView
                    }
                    
                    Spacer()
                    
                    // Action buttons
                    actionButtons
                        .padding(.bottom, 32)
                }
            }
            .sheet(isPresented: $showCamera) {
                BrickCameraView { imageData in
                    Task {
                        await minifigManager.identifyMinifig(imageData: imageData)
                    }
                }
            }
            .sheet(isPresented: $showVault) {
                VaultView()
            }
        }
    }
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    // Animated brick icon
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.title2)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.yellow, .orange],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .rotationEffect(.degrees(animateLogo ? 5 : -5))
                        .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: animateLogo)
                        .onAppear { animateLogo = true }
                    
                    Text("BrickPrice")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.yellow, .red],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                }
                
                Text("Minifig Value Scanner")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Vault button with count
            Button {
                showVault = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "archivebox.fill")
                    Text("\(minifigManager.collection.count)")
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.1))
                .clipShape(Capsule())
            }
        }
        .padding(.horizontal)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            // LEGO minifig silhouette
            ZStack {
                Circle()
                    .fill(Color.yellow.opacity(0.1))
                    .frame(width: 140, height: 140)
                
                Image(systemName: "figure.stand")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.yellow, .orange],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
            
            Text("Scan a Minifigure")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text("Take a photo to identify & price")
                .font(.subheadline)
                .foregroundColor(.gray)
            
            // Example rarity badges
            HStack(spacing: 12) {
                ForEach(["Common", "Rare", "Ultra Rare"], id: \.self) { rarity in
                    Text(rarity)
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(rarityColor(rarity))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(rarityColor(rarity).opacity(0.2))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(32)
        .background(
            RoundedRectangle(cornerRadius: 28)
                .fill(Color.white.opacity(0.05))
                .shadow(color: .black.opacity(0.3), radius: 20)
        )
        .padding(.horizontal, 24)
    }
    
    private var scanningView: some View {
        VStack(spacing: 24) {
            // Spinning brick animation
            ZStack {
                ForEach(0..<4) { i in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.yellow)
                        .frame(width: 24, height: 24)
                        .offset(x: CGFloat(i % 2) * 28 - 14, y: CGFloat(i / 2) * 28 - 14)
                }
            }
            .rotationEffect(.degrees(minifigManager.isScanning ? 360 : 0))
            .animation(.linear(duration: 2).repeatForever(autoreverses: false), value: minifigManager.isScanning)
            
            Text("Identifying...")
                .font(.headline)
                .foregroundColor(.white)
            
            Text("Searching LEGO database")
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding(48)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 28))
    }
    
    private var actionButtons: some View {
        HStack(spacing: 24) {
            // Gallery
            PhotosPicker(selection: $selectedItem, matching: .images) {
                VStack(spacing: 8) {
                    Image(systemName: "photo.stack")
                        .font(.title2)
                    Text("Gallery")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(width: 72, height: 72)
                .background(Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .onChange(of: selectedItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self) {
                        await minifigManager.identifyMinifig(imageData: data)
                    }
                }
            }
            
            // Camera (main)
            Button {
                showCamera = true
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.yellow, .red],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 76, height: 76)
                        .shadow(color: .yellow.opacity(0.4), radius: 16)
                    
                    Image(systemName: "camera.fill")
                        .font(.title)
                        .foregroundColor(.white)
                }
            }
            
            // Search
            Button {
                // Manual search
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.title2)
                    Text("Search")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(width: 72, height: 72)
                .background(Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
        }
    }
    
    private func rarityColor(_ rarity: String) -> Color {
        switch rarity {
        case "Common": return .gray
        case "Rare": return .blue
        case "Ultra Rare": return .purple
        default: return .gray
        }
    }
}

// MARK: - Result Card

struct MinifigResultCard: View {
    let result: MinifigResult
    @EnvironmentObject var minifigManager: MinifigManager
    @State private var isAdded = false
    
    var body: some View {
        VStack(spacing: 16) {
            // Image
            if let imageData = result.imageData,
               let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 140)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            
            // Name & Set
            VStack(spacing: 4) {
                Text(result.name)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                if let setInfo = result.setInfo {
                    Text(setInfo)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
            
            // Rarity badge
            Text(result.rarity)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(result.rarityColor)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(result.rarityColor.opacity(0.2))
                .clipShape(Capsule())
            
            // Pricing
            HStack(spacing: 32) {
                VStack(spacing: 4) {
                    Text("Avg Price")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("$\(result.avgPrice, specifier: "%.2f")")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
                
                Rectangle()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 1, height: 44)
                
                VStack(spacing: 4) {
                    Text("Min-Max")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("$\(result.minPrice, specifier: "%.0f")-$\(result.maxPrice, specifier: "%.0f")")
                        .font(.headline)
                        .foregroundColor(.green)
                }
            }
            
            // Actions
            HStack(spacing: 16) {
                Button {
                    if !isAdded {
                        minifigManager.addToCollection(result)
                        withAnimation(.spring(response: 0.3)) {
                            isAdded = true
                        }
                    }
                } label: {
                    Label(isAdded ? "Added!" : "Add to Vault", systemImage: isAdded ? "checkmark" : "plus")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .background(isAdded ? Color.green : Color.white.opacity(0.1))
                        .clipShape(Capsule())
                }
                
                ShareLink(item: "I found \(result.name) worth $\(String(format: "%.2f", result.avgPrice))! #BrickPrice") {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [.yellow, .red],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                }
            }
        }
        .padding(24)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .padding(.horizontal, 20)
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: Double(a)/255)
    }
}

#Preview {
    BrickPriceContentView()
        .environmentObject(MinifigManager())
}
