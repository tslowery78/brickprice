import SwiftUI
import Foundation

// MARK: - Models

struct MinifigResult: Identifiable, Codable {
    let id: UUID
    let name: String
    let figureID: String? // BrickLink ID like "sw0001"
    let setInfo: String?
    let rarity: String
    let avgPrice: Double
    let minPrice: Double
    let maxPrice: Double
    let imageData: Data?
    let identifiedAt: Date
    
    init(
        id: UUID = UUID(),
        name: String,
        figureID: String? = nil,
        setInfo: String? = nil,
        rarity: String = "Common",
        avgPrice: Double,
        minPrice: Double,
        maxPrice: Double,
        imageData: Data? = nil,
        identifiedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.figureID = figureID
        self.setInfo = setInfo
        self.rarity = rarity
        self.avgPrice = avgPrice
        self.minPrice = minPrice
        self.maxPrice = maxPrice
        self.imageData = imageData
        self.identifiedAt = identifiedAt
    }
    
    var rarityColor: Color {
        switch rarity {
        case "Common": return .gray
        case "Uncommon": return .green
        case "Rare": return .blue
        case "Very Rare": return .purple
        case "Ultra Rare": return .orange
        default: return .gray
        }
    }
}

// MARK: - Manager

@MainActor
class MinifigManager: ObservableObject {
    @Published var currentResult: MinifigResult?
    @Published var isScanning = false
    @Published var collection: [MinifigResult] = []
    @Published var error: String?
    
    private let geminiAPIKey = ProcessInfo.processInfo.environment["GEMINI_API_KEY"] ?? ""
    
    var collectionValue: Double {
        collection.reduce(0) { $0 + $1.avgPrice }
    }
    
    func identifyMinifig(imageData: Data) async {
        isScanning = true
        currentResult = nil
        error = nil
        
        do {
            let identification = try await callGeminiVision(imageData: imageData)
            let pricing = await fetchPricing(for: identification.name)
            
            let result = MinifigResult(
                name: identification.name,
                figureID: identification.figureID,
                setInfo: identification.setInfo,
                rarity: pricing.rarity,
                avgPrice: pricing.avgPrice,
                minPrice: pricing.minPrice,
                maxPrice: pricing.maxPrice,
                imageData: imageData
            )
            
            currentResult = result
            
        } catch {
            self.error = "Identification failed: \(error.localizedDescription)"
        }
        
        isScanning = false
    }
    
    func addToCollection(_ result: MinifigResult) {
        collection.insert(result, at: 0)
        saveCollection()
    }
    
    func removeFromCollection(_ result: MinifigResult) {
        collection.removeAll { $0.id == result.id }
        saveCollection()
    }
    
    private func callGeminiVision(imageData: Data) async throws -> (name: String, figureID: String?, setInfo: String?) {
        let base64Image = imageData.base64EncodedString()
        
        let prompt = """
        Identify this LEGO minifigure. Respond in JSON:
        {
            "name": "Full character name (e.g., 'Darth Vader - Type 2')",
            "figureID": "BrickLink ID if known (e.g., 'sw0586') or null",
            "setInfo": "Set name and number if known (e.g., 'Death Star - 75159') or null",
            "theme": "LEGO theme (Star Wars, Harry Potter, City, etc.)"
        }
        Be as specific as possible about the variant. Look for details like accessories, printing patterns, and colors.
        """
        
        let requestBody: [String: Any] = [
            "contents": [[
                "parts": [
                    ["text": prompt],
                    ["inline_data": ["mime_type": "image/jpeg", "data": base64Image]]
                ]
            ]],
            "generationConfig": ["temperature": 0.1, "maxOutputTokens": 512]
        ]
        
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=\(geminiAPIKey)") else {
            throw MinifigError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            // Fallback for demo
            return (name: "LEGO Minifigure", figureID: nil, setInfo: nil)
        }
        
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let candidates = json["candidates"] as? [[String: Any]],
           let content = candidates.first?["content"] as? [String: Any],
           let parts = content["parts"] as? [[String: Any]],
           let text = parts.first?["text"] as? String {
            
            if let jsonStart = text.firstIndex(of: "{"),
               let jsonEnd = text.lastIndex(of: "}") {
                let jsonString = String(text[jsonStart...jsonEnd])
                if let jsonData = jsonString.data(using: .utf8),
                   let parsed = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
                    return (
                        name: parsed["name"] as? String ?? "Unknown Minifigure",
                        figureID: parsed["figureID"] as? String,
                        setInfo: parsed["setInfo"] as? String
                    )
                }
            }
        }
        
        return (name: "LEGO Minifigure", figureID: nil, setInfo: nil)
    }
    
    private func fetchPricing(for name: String) async -> (rarity: String, avgPrice: Double, minPrice: Double, maxPrice: Double) {
        // In production: call BrickLink API
        // For MVP: simulate based on keywords
        
        let searchTerms = name.lowercased()
        
        // Star Wars licensed figs tend to be more valuable
        if searchTerms.contains("darth vader") || searchTerms.contains("luke skywalker") {
            return ("Rare", Double.random(in: 15...45), 10, 60)
        } else if searchTerms.contains("boba fett") || searchTerms.contains("mandalorian") {
            return ("Very Rare", Double.random(in: 25...80), 20, 120)
        } else if searchTerms.contains("chrome") || searchTerms.contains("gold") || searchTerms.contains("exclusive") {
            return ("Ultra Rare", Double.random(in: 100...500), 80, 800)
        } else if searchTerms.contains("harry potter") || searchTerms.contains("batman") {
            return ("Uncommon", Double.random(in: 8...25), 5, 40)
        } else if searchTerms.contains("city") || searchTerms.contains("generic") {
            return ("Common", Double.random(in: 1...5), 0.5, 8)
        } else {
            return ("Uncommon", Double.random(in: 5...20), 3, 35)
        }
    }
    
    private func saveCollection() {
        if let encoded = try? JSONEncoder().encode(collection) {
            UserDefaults.standard.set(encoded, forKey: "minifigCollection")
        }
    }
    
    func loadCollection() {
        if let data = UserDefaults.standard.data(forKey: "minifigCollection"),
           let decoded = try? JSONDecoder().decode([MinifigResult].self, from: data) {
            collection = decoded
        }
    }
}

enum MinifigError: Error {
    case invalidURL
    case apiError(String)
}
