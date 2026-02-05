import SwiftUI

struct VaultView: View {
    @EnvironmentObject var minifigManager: MinifigManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "0d1b2a")
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Value summary card
                    valueSummaryCard
                        .padding()
                    
                    if minifigManager.collection.isEmpty {
                        emptyVaultView
                    } else {
                        collectionGrid
                    }
                }
            }
            .navigationTitle("My Vault")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.yellow)
                }
            }
            .toolbarBackground(Color(hex: "0d1b2a"), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }
    
    private var valueSummaryCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Collection Value")
                    .font(.caption)
                    .foregroundColor(.gray)
                Text("$\(minifigManager.collectionValue, specifier: "%.2f")")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing)
                    )
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("Minifigs")
                    .font(.caption)
                    .foregroundColor(.gray)
                Text("\(minifigManager.collection.count)")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
    
    private var emptyVaultView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "archivebox")
                .font(.system(size: 56))
                .foregroundColor(.gray)
            Text("Your vault is empty")
                .font(.headline)
                .foregroundColor(.gray)
            Text("Scan minifigs and add them here")
                .font(.subheadline)
                .foregroundColor(.gray.opacity(0.7))
            Spacer()
        }
    }
    
    private var collectionGrid: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                ForEach(minifigManager.collection) { minifig in
                    VaultItemCard(minifig: minifig)
                }
            }
            .padding()
        }
    }
}

struct VaultItemCard: View {
    let minifig: MinifigResult
    @EnvironmentObject var minifigManager: MinifigManager
    
    var body: some View {
        VStack(spacing: 8) {
            if let imageData = minifig.imageData,
               let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 100)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.1))
                    .frame(height: 100)
                    .overlay(
                        Image(systemName: "figure.stand")
                            .font(.title)
                            .foregroundColor(.gray)
                    )
            }
            
            Text(minifig.name)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .lineLimit(2)
                .multilineTextAlignment(.center)
            
            Text("$\(minifig.avgPrice, specifier: "%.2f")")
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundColor(.green)
            
            Text(minifig.rarity)
                .font(.caption2)
                .foregroundColor(minifig.rarityColor)
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .contextMenu {
            Button(role: .destructive) {
                minifigManager.removeFromCollection(minifig)
            } label: {
                Label("Remove", systemImage: "trash")
            }
        }
    }
}

#Preview {
    VaultView()
        .environmentObject(MinifigManager())
}
