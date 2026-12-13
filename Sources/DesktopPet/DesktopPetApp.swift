import AppKit
import SwiftUI

@main
struct DesktopPetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("DesktopPet", systemImage: "pawprint.fill") {
            MenuBarContentView(manager: appDelegate.manager)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let manager = PetManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }

    func applicationWillTerminate(_ notification: Notification) {
        manager.stopAll()
    }
}

struct MenuBarContentView: View {
    @Bindable var manager: PetManager

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Button {
                    manager.toggleAllPets()
                } label: {
                    Label(
                        manager.arePetsHidden ? "Turn Pets On" : "Turn All Pets Off",
                        systemImage: manager.arePetsHidden ? "pawprint.fill" : "eye.slash.fill"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(manager.arePetsHidden ? .accentColor : .secondary)

                Button {
                    PetSoundEngine.shared.isMuted.toggle()
                } label: {
                    Image(systemName: PetSoundEngine.shared.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                }
                .buttonStyle(.bordered)
                .help(PetSoundEngine.shared.isMuted ? "Unmute Pet Sounds" : "Mute Pet Sounds")
            }

            if manager.pets.count > 1 && !manager.arePetsHidden {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(manager.pets) { pet in
                            Button {
                                manager.selectedPetID = pet.id
                            } label: {
                                Text("\(pet.species.icon) \(pet.species.defaultName)")
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(
                                        Capsule()
                                            .fill(manager.selectedPet?.id == pet.id ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.12))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            if let pet = manager.selectedPet {
                SelectedPetSection(pet: pet, manager: manager)
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Add a Pet")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Spawn All 6") {
                        manager.spawnAllSpecies()
                    }
                    .font(.caption)
                    .buttonStyle(.link)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                    ForEach(PetSpecies.allCases) { species in
                        Button {
                            manager.spawnPet(species: species)
                        } label: {
                            Text("\(species.icon) \(species.rawValue)")
                                .font(.caption)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }

            Divider()

            HStack {
                if let pet = manager.selectedPet {
                    Button("Reset Position") {
                        pet.resetPosition()
                    }
                }
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
            }
        }
        .padding(14)
        .frame(width: 280)
    }
}

private struct SelectedPetSection: View {
    @Bindable var pet: PetViewModel
    var manager: PetManager

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(pet.species.icon)
                    .font(.title)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(pet.species.defaultName) · \(pet.species.rawValue)")
                        .font(.headline)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if manager.pets.count > 1 {
                    Button {
                        manager.removePet(pet)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Send \(pet.species.defaultName) home")
                }
            }

            VStack(spacing: 4) {
                HStack {
                    Text("Stats")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Max All") {
                        pet.hunger = 1.0
                        pet.happiness = 1.0
                        pet.energy = 1.0
                        pet.spawnParticles(symbol: "✦", color: .yellow, count: 4)
                    }
                    .font(.caption)
                    .buttonStyle(.link)
                }

                statSlider(title: "Hunger", value: $pet.hunger, color: .orange)
                statSlider(title: "Happiness", value: $pet.happiness, color: .pink)
                statSlider(title: "Energy", value: $pet.energy, color: .indigo)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                Button { pet.pet() } label: {
                    Label("Pet", systemImage: "heart.fill").frame(maxWidth: .infinity)
                }
                Button { pet.feed() } label: {
                    Label("Feed", systemImage: "mouth.fill").frame(maxWidth: .infinity)
                }
                Button { pet.startChasingCursor() } label: {
                    Label("Chase", systemImage: "cursorarrow.motionlines").frame(maxWidth: .infinity)
                }
                Button { pet.toggleSleep() } label: {
                    Label(
                        pet.action == .sleeping ? "Wake" : "Nap",
                        systemImage: pet.action == .sleeping ? "sun.max.fill" : "moon.zzz.fill"
                    )
                    .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.bordered)

            Toggle("Wander Around", isOn: $pet.wanderEnabled)

            Picker("Pet Type", selection: Binding(
                get: { pet.species },
                set: { pet.switchSpecies(to: $0) }
            )) {
                ForEach(PetSpecies.allCases) { species in
                    Text("\(species.icon) \(species.defaultName) (\(species.rawValue))").tag(species)
                }
            }
            .pickerStyle(.menu)

            Picker("Skin", selection: $pet.skin) {
                ForEach(PetSkin.allCases) { skin in
                    Text(skin.rawValue).tag(skin)
                }
            }
            .pickerStyle(.menu)
        }
    }

    private var statusText: String {
        switch pet.action {
        case .idle: "Chilling on your desktop"
        case .walking: "Going for a stroll"
        case .dragging: "Held in the air!"
        case .happy: "So happy! ♥"
        case .eating: "Enjoying a snack"
        case .sleeping: "Taking a cozy nap"
        case .chasing: "Chasing your cursor!"
        }
    }

    private func statSlider(title: String, value: Binding<Double>, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.caption)
                .frame(width: 62, alignment: .leading)
            Slider(value: value, in: 0.0...1.0)
                .tint(color)
                .controlSize(.small)
            Text("\(Int((value.wrappedValue * 100).rounded()))%")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 34, alignment: .trailing)
        }
    }
}
