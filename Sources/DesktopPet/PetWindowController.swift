import AppKit
import SwiftUI

@MainActor
@Observable
final class PetManager {
    var pets: [PetViewModel] = []
    var selectedPetID: UUID?
    var arePetsHidden: Bool = false
    private var controllers: [UUID: PetWindowController] = [:]

    var selectedPet: PetViewModel? {
        pets.first(where: { $0.id == selectedPetID }) ?? pets.first
    }

    init() {
        spawnPet(species: .cat)
    }

    @discardableResult
    func spawnPet(species: PetSpecies) -> PetViewModel {
        let vm = PetViewModel(species: species)
        let offsetIndex = CGFloat(pets.count)
        let controller = PetWindowController(viewModel: vm, horizontalOffset: offsetIndex * 90)

        vm.spawnPetHandler = { [weak self] newSpecies in
            self?.spawnPet(species: newSpecies)
        }
        vm.neighborsProvider = { [weak self, weak vm] in
            guard let self, let vm else { return [] }
            return self.pets.filter { $0.id != vm.id }
        }
        vm.removeSelfHandler = { [weak self, weak vm] in
            guard let self, let vm else { return }
            self.removePet(vm)
        }

        pets.append(vm)
        controllers[vm.id] = controller
        selectedPetID = vm.id
        updateCanRemoveFlags()

        controller.show()
        if arePetsHidden {
            arePetsHidden = false
            for existingPet in pets where existingPet.id != vm.id {
                existingPet.resumeLoop()
                controllers[existingPet.id]?.show()
            }
        }
        vm.say(species.greeting)
        return vm
    }

    func toggleAllPets() {
        arePetsHidden.toggle()
        for pet in pets {
            if arePetsHidden {
                pet.stopLoop()
                controllers[pet.id]?.hide()
            } else {
                pet.resumeLoop()
                controllers[pet.id]?.show()
            }
        }
    }

    func removePet(_ pet: PetViewModel) {
        guard pets.count > 1 else { return }
        pet.stopLoop()
        controllers[pet.id]?.close()
        controllers.removeValue(forKey: pet.id)
        pets.removeAll { $0.id == pet.id }
        if selectedPetID == pet.id {
            selectedPetID = pets.first?.id
        }
        updateCanRemoveFlags()
    }

    func spawnAllSpecies() {
        let existing = Set(pets.map(\.species))
        for species in PetSpecies.allCases where !existing.contains(species) {
            spawnPet(species: species)
        }
    }

    func stopAll() {
        for pet in pets {
            pet.stopLoop()
        }
    }

    private func updateCanRemoveFlags() {
        let canRemove = pets.count > 1
        for pet in pets {
            pet.canRemoveSelf = canRemove
        }
    }
}

@MainActor
final class PetWindowController {
    private let window: NSWindow
    private let viewModel: PetViewModel
    private let horizontalOffset: CGFloat

    init(viewModel: PetViewModel, horizontalOffset: CGFloat = 0) {
        self.viewModel = viewModel
        self.horizontalOffset = horizontalOffset

        let size = PetViewModel.windowSize
        let initialOrigin = Self.defaultOrigin(for: size, horizontalOffset: horizontalOffset)

        let window = NSWindow(
            contentRect: NSRect(origin: initialOrigin, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = false
        window.hidesOnDeactivate = false
        window.isReleasedWhenClosed = false

        let hostingView = NSHostingView(rootView: PetCharacterView(viewModel: viewModel))
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        window.contentView = hostingView

        self.window = window

        wireCallbacks()
    }

    func show() {
        window.orderFrontRegardless()
    }

    func hide() {
        window.orderOut(nil)
    }

    func close() {
        window.close()
    }

    private func wireCallbacks() {
        viewModel.windowOriginProvider = { [weak self] in
            self?.window.frame.origin ?? .zero
        }

        viewModel.screenFrameProvider = { [weak self] in
            self?.window.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        }

        viewModel.moveWindowTo = { [weak self] origin in
            guard let self else { return }
            let screen = self.window.screen?.frame ?? NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            let size = PetViewModel.windowSize
            let clampedX = min(max(origin.x, screen.minX - 20), screen.maxX - size.width + 20)
            let clampedY = min(max(origin.y, screen.minY - 20), screen.maxY - size.height + 20)
            self.window.setFrameOrigin(CGPoint(x: clampedX, y: clampedY))
        }

        viewModel.resetPositionHandler = { [weak self] in
            guard let self else { return }
            let origin = Self.defaultOrigin(for: PetViewModel.windowSize, horizontalOffset: self.horizontalOffset)
            self.window.setFrameOrigin(origin)
        }
    }

    private static func defaultOrigin(for size: CGSize, horizontalOffset: CGFloat) -> CGPoint {
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let rawX = visible.maxX - size.width - 80 - horizontalOffset
        let clampedX = max(visible.minX + 20, rawX)
        return CGPoint(
            x: clampedX,
            y: visible.minY - 30
        )
    }
}
