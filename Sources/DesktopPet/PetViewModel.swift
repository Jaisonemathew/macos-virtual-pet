import AppKit
import SwiftUI

@MainActor
@Observable
final class PetViewModel: Identifiable {
    let id = UUID()
    var species: PetSpecies
    var action: PetAction = .idle
    var facingRight: Bool = true
    var skin: PetSkin = .defaultLook
    var wanderEnabled: Bool = true {
        didSet {
            if !wanderEnabled && action == .walking {
                wanderTargetX = nil
                action = .idle
                nextDecisionTime = Date().addingTimeInterval(2.0)
            }
        }
    }

    var hunger: Double = 0.85
    var happiness: Double = 0.90
    var energy: Double = 0.95

    var isBlinking: Bool = false
    var earTwitch: Bool = false
    var walkPhase: Double = 0
    var squashScale: CGSize = CGSize(width: 1, height: 1)
    var dragTilt: Double = 0

    var speechBubble: String?
    var particles: [FloatingParticle] = []

    var windowOriginProvider: (() -> CGPoint)?
    var screenFrameProvider: (() -> NSRect)?
    var moveWindowTo: ((CGPoint) -> Void)?
    var resetPositionHandler: (() -> Void)?
    var removeSelfHandler: (() -> Void)?
    var spawnPetHandler: ((PetSpecies) -> Void)?
    var neighborsProvider: (() -> [PetViewModel])?
    var canRemoveSelf: Bool = false

    private var tickTask: Task<Void, Never>?
    private var speechTask: Task<Void, Never>?
    private var actionEndTime: Date?
    private var wanderTargetX: CGFloat?
    private var nextDecisionTime: Date = Date().addingTimeInterval(2.0)
    private var nextBlinkTime: Date = Date().addingTimeInterval(2.5)
    private var nextSleepParticleTime: Date = Date()
    private var socialCooldownUntil: Date = Date().addingTimeInterval(3.0)
    private var nextSocialCheckTime: Date = Date().addingTimeInterval(0.5)
    private var dragStartWindowOrigin: CGPoint?
    private var dragStartMouseLocation: CGPoint?
    private var lastDragMouseLocation: CGPoint?
    private var targetDragTilt: Double = 0

    static let windowSize = CGSize(width: 180, height: 180)

    init(species: PetSpecies = .cat) {
        self.species = species
        startLoop()
    }

    func stopLoop() {
        tickTask?.cancel()
        tickTask = nil
        speechTask?.cancel()
    }

    func resumeLoop() {
        guard tickTask == nil else { return }
        startLoop()
    }

    // MARK: - User Interactions

    func pet() {
        if action == .sleeping {
            wakeUp()
            return
        }
        action = .happy
        actionEndTime = Date().addingTimeInterval(1.6)
        happiness = min(1.0, happiness + 0.12)
        triggerSquash(x: 1.12, y: 0.88)
        spawnParticles(symbol: "♥", color: .pink, count: 4)
        PetSoundEngine.shared.playSound(for: species)
        say(species.pettedPhrases.randomElement() ?? "♥")
    }

    func feed() {
        if action == .sleeping {
            wakeUp()
        }
        action = .eating
        actionEndTime = Date().addingTimeInterval(2.2)
        hunger = min(1.0, hunger + 0.30)
        happiness = min(1.0, happiness + 0.08)
        triggerSquash(x: 1.08, y: 0.92)
        spawnParticles(symbol: species.favoriteTreatSymbol, color: .orange, count: 3)
        say(PetPhrases.fed.randomElement()!)
    }

    func switchSpecies(to newSpecies: PetSpecies) {
        species = newSpecies
        triggerSquash(x: 1.15, y: 0.85)
        spawnParticles(symbol: "✦", color: .yellow, count: 4)
        say(newSpecies.greeting)
    }

    func startChasingCursor() {
        if action == .sleeping {
            wakeUp()
        }
        action = .chasing
        actionEndTime = Date().addingTimeInterval(10.0)
        energy = max(0.05, energy - 0.08)
        happiness = min(1.0, happiness + 0.15)
        say(PetPhrases.chasing.randomElement()!)
        spawnParticles(symbol: "✦", color: .yellow, count: 3)
    }

    func toggleSleep() {
        if action == .sleeping {
            wakeUp()
        } else {
            action = .sleeping
            actionEndTime = nil
            wanderTargetX = nil
            say("Zzz...")
            spawnParticles(symbol: "Z", color: .indigo, count: 1)
        }
    }

    func wakeUp() {
        action = .idle
        actionEndTime = nil
        nextDecisionTime = Date().addingTimeInterval(1.5)
        triggerSquash(x: 0.92, y: 1.10)
        say(PetPhrases.waking.randomElement()!)
    }

    func resetPosition() {
        resetPositionHandler?()
        triggerSquash(x: 1.10, y: 0.90)
        say("I'm back!")
    }

    // MARK: - Dragging

    func beginDrag() {
        if dragStartWindowOrigin == nil {
            dragStartWindowOrigin = windowOriginProvider?()
            let mouse = NSEvent.mouseLocation
            dragStartMouseLocation = mouse
            lastDragMouseLocation = mouse
            action = .dragging
            actionEndTime = nil
            wanderTargetX = nil
            triggerSquash(x: 0.90, y: 1.12)
            say(PetPhrases.pickedUp.randomElement()!)
        }
    }

    func updateDrag() {
        guard let startOrigin = dragStartWindowOrigin,
              let startMouse = dragStartMouseLocation else { return }

        let currentMouse = NSEvent.mouseLocation
        let dx = currentMouse.x - startMouse.x
        let dy = currentMouse.y - startMouse.y

        if let lastMouse = lastDragMouseLocation {
            let vx = currentMouse.x - lastMouse.x
            if abs(vx) > 0.8 {
                facingRight = vx > 0
            }
            // Lean gently into the swing velocity, clamped to [-18, 18] degrees
            targetDragTilt = min(max(-vx * 1.4, -18), 18)
        }
        lastDragMouseLocation = currentMouse

        let newOrigin = CGPoint(
            x: startOrigin.x + dx,
            y: startOrigin.y + dy
        )
        moveWindowTo?(newOrigin)
    }

    func endDrag() {
        dragStartWindowOrigin = nil
        dragStartMouseLocation = nil
        lastDragMouseLocation = nil
        targetDragTilt = 0
        dragTilt = 0
        action = .idle
        nextDecisionTime = Date().addingTimeInterval(1.5)
        triggerSquash(x: 1.18, y: 0.82)
    }

    // MARK: - Helpers

    func say(_ text: String, duration: TimeInterval = 2.4) {
        speechBubble = text
        speechTask?.cancel()
        speechTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            self?.speechBubble = nil
        }
    }

    func spawnParticles(symbol: String, color: Color, count: Int) {
        for i in 0..<count {
            let p = FloatingParticle(
                symbol: symbol,
                color: color,
                startX: CGFloat.random(in: -22...22),
                startY: CGFloat.random(in: -10...10),
                driftX: CGFloat(i - count / 2) * 10 + CGFloat.random(in: -8...8)
            )
            particles.append(p)
        }
        if particles.count > 18 {
            particles.removeFirst(particles.count - 18)
        }
    }

    private func triggerSquash(x: CGFloat, y: CGFloat) {
        withAnimation(.spring(response: 0.18, dampingFraction: 0.45)) {
            squashScale = CGSize(width: x, height: y)
        }
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(160))
            withAnimation(.spring(response: 0.30, dampingFraction: 0.55)) {
                self?.squashScale = CGSize(width: 1, height: 1)
            }
        }
    }

    // MARK: - Main Simulation Loop (~30 FPS)

    private func startLoop() {
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(33))
                guard let self else { break }
                self.tick()
            }
        }
    }

    private func tick() {
        let now = Date()

        // Clean up expired particles
        particles.removeAll { now.timeIntervalSince($0.createdAt) > 1.3 }

        // Gentle stat drift
        hunger = max(0.05, hunger - 0.00012)
        happiness = max(0.05, happiness - 0.00008)
        if action == .sleeping {
            energy = min(1.0, energy + 0.0012)
            if now >= nextSleepParticleTime {
                spawnParticles(symbol: "Z", color: .indigo.opacity(0.85), count: 1)
                nextSleepParticleTime = now.addingTimeInterval(1.4)
            }
            if energy >= 0.99 && now.timeIntervalSince(nextDecisionTime) > 12 {
                wakeUp()
            }
            return
        } else {
            energy = max(0.05, energy - 0.00007)
        }

        // Blinking & ear twitch
        if now >= nextBlinkTime && action != .happy && action != .dragging {
            isBlinking = true
            nextBlinkTime = now.addingTimeInterval(Double.random(in: 2.4...5.5))
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(130))
                self?.isBlinking = false
            }
            if Bool.random() {
                earTwitch = true
                Task { [weak self] in
                    try? await Task.sleep(for: .milliseconds(180))
                    self?.earTwitch = false
                }
            }
        }

        // Timed action expiration
        if let endTime = actionEndTime, now >= endTime {
            actionEndTime = nil
            action = .idle
            nextDecisionTime = now.addingTimeInterval(Double.random(in: 1.5...3.5))
        }

        // Social check with nearby pets
        if now >= nextSocialCheckTime {
            nextSocialCheckTime = now.addingTimeInterval(0.35)
            if (action == .idle || action == .walking) && now >= socialCooldownUntil {
                checkSocialInteractions(now: now)
            }
        }

        // Movement per state
        switch action {
        case .walking:
            stepWalking(now: now)
        case .chasing:
            stepChasing()
        case .idle:
            if wanderEnabled && now >= nextDecisionTime {
                decideNextAutonomousAction(now: now)
            }
        case .dragging:
            // Smoothly damp tilt toward targetDragTilt and decay target toward 0
            dragTilt += (targetDragTilt - dragTilt) * 0.25
            targetDragTilt *= 0.82
        case .happy, .eating, .sleeping:
            break
        }
    }

    private func decideNextAutonomousAction(now: Date) {
        if energy < 0.18 {
            toggleSleep()
            return
        }
        guard let screen = screenFrameProvider?(), let origin = windowOriginProvider?() else {
            nextDecisionTime = now.addingTimeInterval(2.0)
            return
        }

        let roll = Double.random(in: 0...1)
        if roll < 0.40, let friend = neighborsProvider?().randomElement(), let friendOrigin = friend.windowOriginProvider?() {
            let sideOffset: CGFloat = origin.x < friendOrigin.x ? -68 : 68
            let minX = screen.minX + 20
            let maxX = screen.maxX - Self.windowSize.width - 20
            let targetX = min(max(friendOrigin.x + sideOffset, minX), maxX)
            if abs(targetX - origin.x) > 30 {
                wanderTargetX = targetX
                facingRight = targetX > origin.x
                action = .walking
                if Double.random(in: 0...1) < 0.45 {
                    say("Hi \(friend.species.defaultName)!")
                }
                return
            }
        }

        if roll < 0.72 {
            // Pick a target X within visible screen bounds
            let minX = screen.minX + 20
            let maxX = screen.maxX - Self.windowSize.width - 20
            if maxX > minX {
                let targetX = CGFloat.random(in: minX...maxX)
                if abs(targetX - origin.x) > 30 {
                    wanderTargetX = targetX
                    facingRight = targetX > origin.x
                    action = .walking
                    return
                }
            }
        }
        nextDecisionTime = now.addingTimeInterval(Double.random(in: 2.0...4.5))
    }

    // MARK: - Pet-to-Pet Social Interactions

    private func checkSocialInteractions(now: Date) {
        guard let myOrigin = windowOriginProvider?(),
              let neighbors = neighborsProvider?(),
              !neighbors.isEmpty else { return }

        for other in neighbors {
            guard now >= other.socialCooldownUntil,
                  let otherOrigin = other.windowOriginProvider?() else { continue }

            let dist = hypot(otherOrigin.x - myOrigin.x, otherOrigin.y - myOrigin.y)
            guard dist < 95 else { continue }

            let cooldown = Double.random(in: 10.0...18.0)

            if other.action == .sleeping {
                socialCooldownUntil = now.addingTimeInterval(cooldown)
                if Double.random(in: 0...1) < 0.45 {
                    wanderTargetX = nil
                    facingRight = otherOrigin.x >= myOrigin.x
                    action = .sleeping
                    say("Cozy... Zzz")
                }
                return
            }

            if other.action == .idle || other.action == .walking {
                socialCooldownUntil = now.addingTimeInterval(cooldown)
                other.socialCooldownUntil = now.addingTimeInterval(cooldown)
                performSocialPlay(with: other, myOrigin: myOrigin, otherOrigin: otherOrigin, now: now)
                return
            }
        }
    }

    private func performSocialPlay(with other: PetViewModel, myOrigin: CGPoint, otherOrigin: CGPoint, now: Date) {
        wanderTargetX = nil
        other.wanderTargetX = nil

        facingRight = otherOrigin.x >= myOrigin.x
        other.facingRight = myOrigin.x >= otherOrigin.x

        let interactionType = Int.random(in: 0...2)
        switch interactionType {
        case 0:
            // Friendly greeting & happy bounce
            action = .happy
            actionEndTime = now.addingTimeInterval(2.0)
            happiness = min(1.0, happiness + 0.12)
            triggerSquash(x: 1.12, y: 0.88)
            spawnParticles(symbol: "♥", color: .pink, count: 3)
            say(["Hi \(other.species.defaultName)!", "Boop!", "Bestie! ♥"].randomElement()!)

            Task { [weak other] in
                try? await Task.sleep(for: .milliseconds(550))
                guard let other, other.action != .dragging else { return }
                other.action = .happy
                other.actionEndTime = Date().addingTimeInterval(1.8)
                other.happiness = min(1.0, other.happiness + 0.12)
                other.triggerSquash(x: 1.12, y: 0.88)
                other.spawnParticles(symbol: "♥", color: .pink, count: 3)
                other.say(other.species.pettedPhrases.randomElement() ?? "♥")
            }

        case 1:
            // Playful tag / zoomie hop
            action = .happy
            actionEndTime = now.addingTimeInterval(1.6)
            triggerSquash(x: 1.15, y: 0.85)
            spawnParticles(symbol: "✦", color: .yellow, count: 3)
            say("Wanna play?!")

            Task { [weak other] in
                try? await Task.sleep(for: .milliseconds(500))
                guard let other, other.action != .dragging else { return }
                other.action = .happy
                other.actionEndTime = Date().addingTimeInterval(1.6)
                other.triggerSquash(x: 1.15, y: 0.85)
                other.spawnParticles(symbol: "✦", color: .yellow, count: 3)
                other.say(["Tag!", "Hehe!", "Zoomies!"].randomElement()!)
            }

        default:
            // Share a treat
            action = .happy
            actionEndTime = now.addingTimeInterval(1.6)
            say("For you, \(other.species.defaultName)!")
            spawnParticles(symbol: other.species.favoriteTreatSymbol, color: .orange, count: 2)

            Task { [weak other] in
                try? await Task.sleep(for: .milliseconds(600))
                guard let other, other.action != .dragging else { return }
                other.action = .eating
                other.actionEndTime = Date().addingTimeInterval(1.8)
                other.hunger = min(1.0, other.hunger + 0.15)
                other.happiness = min(1.0, other.happiness + 0.10)
                other.triggerSquash(x: 1.08, y: 0.92)
                other.say("Yum! Thanks!")
            }
        }
    }

    private func stepWalking(now: Date) {
        guard wanderEnabled, let targetX = wanderTargetX, let origin = windowOriginProvider?() else {
            wanderTargetX = nil
            action = .idle
            nextDecisionTime = now.addingTimeInterval(2.0)
            return
        }
        let dx = targetX - origin.x
        let speed: CGFloat = 2.1
        if abs(dx) <= speed {
            moveWindowTo?(CGPoint(x: targetX, y: origin.y))
            wanderTargetX = nil
            action = .idle
            nextDecisionTime = now.addingTimeInterval(Double.random(in: 2.0...5.0))
        } else {
            let step = dx > 0 ? speed : -speed
            facingRight = step > 0
            walkPhase += 0.32
            moveWindowTo?(CGPoint(x: origin.x + step, y: origin.y))
        }
    }

    private func stepChasing() {
        guard let origin = windowOriginProvider?() else { return }
        let mouse = NSEvent.mouseLocation
        // Target center of the pet window near the cursor
        let targetOrigin = CGPoint(
            x: mouse.x - Self.windowSize.width / 2,
            y: mouse.y - Self.windowSize.height / 2 + 12
        )
        let dx = targetOrigin.x - origin.x
        let dy = targetOrigin.y - origin.y
        let dist = hypot(dx, dy)
        let speed: CGFloat = 6.5

        if dist <= speed {
            spawnParticles(symbol: "✦", color: .yellow, count: 1)
            return
        }

        facingRight = dx >= 0
        walkPhase += 0.52
        let nx = origin.x + (dx / dist) * speed
        let ny = origin.y + (dy / dist) * speed
        moveWindowTo?(CGPoint(x: nx, y: ny))
    }
}
