import SwiftUI

enum PetAction: Equatable {
    case idle
    case walking
    case dragging
    case happy
    case eating
    case sleeping
    case chasing
}

enum PetSpecies: String, CaseIterable, Identifiable {
    case cat = "Cat"
    case shiba = "Shiba Inu"
    case bunny = "Bunny"
    case fox = "Fox"
    case penguin = "Penguin"
    case frog = "Frog"

    var id: String { rawValue }

    var defaultName: String {
        switch self {
        case .cat: "Mochi"
        case .shiba: "Biscuit"
        case .bunny: "Clover"
        case .fox: "Rusty"
        case .penguin: "Pebble"
        case .frog: "Sprout"
        }
    }

    var icon: String {
        switch self {
        case .cat: "🐱"
        case .shiba: "🐕"
        case .bunny: "🐰"
        case .fox: "🦊"
        case .penguin: "🐧"
        case .frog: "🐸"
        }
    }

    var favoriteTreatSymbol: String {
        switch self {
        case .cat: "🐟"
        case .shiba: "🦴"
        case .bunny: "🥕"
        case .fox: "🍇"
        case .penguin: "🐟"
        case .frog: "🍓"
        }
    }

    var greeting: String {
        switch self {
        case .cat: "Meow! I'm Mochi~"
        case .shiba: "Woof! I'm Biscuit!"
        case .bunny: "*hop hop* Hi, I'm Clover!"
        case .fox: "Yip! Rusty reporting in!"
        case .penguin: "Noot noot! I'm Pebble!"
        case .frog: "Ribbit! I'm Sprout!"
        }
    }

    var pettedPhrases: [String] {
        switch self {
        case .cat: ["Purrr~", "Meow! ♥", "More pats!", "*happy wiggle*", "Nyaa!"]
        case .shiba: ["Woof! ♥", "*tail wagging*", "Good boy!", "Bork bork!", "So happy~"]
        case .bunny: ["*nose wiggle*", "*happy thump*", "So soft~", "Hop hop! ♥", "Yay!"]
        case .fox: ["Yip yip! ♥", "*fluffy tail*", "Hehe~", "Clever pats!", "So cozy~"]
        case .penguin: ["Noot noot! ♥", "*happy flap*", "Waddle~", "Brr-illiant!", "Chirp!"]
        case .frog: ["Ribbit! ♥", "*boing*", "Croak~", "Moist & happy!", "Kerplunk!"]
        }
    }

    var bodyColor: Color {
        switch self {
        case .cat: Color(red: 0.99, green: 0.96, blue: 0.90)
        case .shiba: Color(red: 0.94, green: 0.68, blue: 0.34)
        case .bunny: Color(red: 0.98, green: 0.94, blue: 0.96)
        case .fox: Color(red: 0.93, green: 0.43, blue: 0.20)
        case .penguin: Color(red: 0.20, green: 0.24, blue: 0.32)
        case .frog: Color(red: 0.45, green: 0.80, blue: 0.42)
        }
    }

    var bellyColor: Color {
        switch self {
        case .cat: Color.white
        case .shiba: Color(red: 0.99, green: 0.94, blue: 0.84)
        case .bunny: Color(red: 1.0, green: 0.98, blue: 0.99)
        case .fox: Color(red: 0.99, green: 0.95, blue: 0.90)
        case .penguin: Color(red: 0.97, green: 0.98, blue: 1.0)
        case .frog: Color(red: 0.82, green: 0.95, blue: 0.72)
        }
    }

    var accentColor: Color {
        switch self {
        case .cat: Color(red: 1.0, green: 0.72, blue: 0.76)
        case .shiba: Color(red: 0.98, green: 0.85, blue: 0.68)
        case .bunny: Color(red: 1.0, green: 0.72, blue: 0.80)
        case .fox: Color(red: 0.22, green: 0.16, blue: 0.16)
        case .penguin: Color(red: 1.0, green: 0.68, blue: 0.20)
        case .frog: Color(red: 0.34, green: 0.66, blue: 0.32)
        }
    }

    var outlineColor: Color {
        switch self {
        case .penguin: Color(red: 0.10, green: 0.12, blue: 0.18)
        default: Color(red: 0.24, green: 0.19, blue: 0.21)
        }
    }

    var collarColor: Color {
        switch self {
        case .cat: Color(red: 0.95, green: 0.38, blue: 0.44)
        case .shiba: Color(red: 0.85, green: 0.24, blue: 0.24)
        case .bunny: Color(red: 0.96, green: 0.56, blue: 0.76)
        case .fox: Color(red: 0.24, green: 0.62, blue: 0.48)
        case .penguin: Color(red: 0.92, green: 0.30, blue: 0.36)
        case .frog: Color(red: 0.98, green: 0.78, blue: 0.24)
        }
    }
}

enum PetSkin: String, CaseIterable, Identifiable {
    case defaultLook = "Classic"
    case midnight = "Midnight"
    case pastel = "Pastel"
    case golden = "Golden"

    var id: String { rawValue }

    func bodyColor(for species: PetSpecies) -> Color {
        switch self {
        case .defaultLook: species.bodyColor
        case .midnight: Color(red: 0.18, green: 0.19, blue: 0.25)
        case .pastel: Color(red: 0.86, green: 0.82, blue: 0.98)
        case .golden: Color(red: 0.99, green: 0.82, blue: 0.42)
        }
    }

    func bellyColor(for species: PetSpecies) -> Color {
        switch self {
        case .defaultLook: species.bellyColor
        case .midnight: Color(red: 0.30, green: 0.31, blue: 0.38)
        case .pastel: Color(red: 0.97, green: 0.95, blue: 1.0)
        case .golden: Color(red: 1.0, green: 0.95, blue: 0.80)
        }
    }
}

struct FloatingParticle: Identifiable {
    let id = UUID()
    let symbol: String
    let color: Color
    let startX: CGFloat
    let startY: CGFloat
    let driftX: CGFloat
    let createdAt: Date = Date()
}

enum PetPhrases {
    static let fed = [
        "Nom nom nom!",
        "Yummy!!",
        "Best treat ever!",
        "*cronch*",
        "Thank you!"
    ]

    static let pickedUp = [
        "Whoa!!",
        "Put me down!",
        "Flying pet!",
        "Wheee~",
        "Eek!"
    ]

    static let chasing = [
        "Gotcha!",
        "Zoomies!!",
        "Wait up!",
        "Target locked!"
    ]

    static let waking = [
        "*yawn*",
        "Good morning!",
        "Nap over~"
    ]
}
