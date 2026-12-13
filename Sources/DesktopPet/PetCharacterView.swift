import SwiftUI

struct PetCharacterView: View {
    @Bindable var viewModel: PetViewModel

    private var bodyColor: Color { viewModel.skin.bodyColor(for: viewModel.species) }
    private var bellyColor: Color { viewModel.skin.bellyColor(for: viewModel.species) }
    private var outlineColor: Color { viewModel.species.outlineColor }

    var body: some View {
        ZStack {
            // Floating particles
            TimelineView(.animation) { timeline in
                let now = timeline.date
                ForEach(viewModel.particles) { particle in
                    let age = now.timeIntervalSince(particle.createdAt)
                    let progress = min(max(age / 1.3, 0), 1)
                    Text(particle.symbol)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(particle.color)
                        .offset(
                            x: particle.startX + particle.driftX * progress,
                            y: particle.startY - 26 - CGFloat(progress) * 44
                        )
                        .opacity(1.0 - progress)
                        .scaleEffect(0.8 + 0.4 * sin(progress * .pi))
                }
            }
            .allowsHitTesting(false)

            // Speech bubble
            if let text = viewModel.speechBubble {
                Text(text)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(.regularMaterial)
                            .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                    )
                    .offset(y: viewModel.species == .bunny ? -80 : -68)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)
            }

            // Main character
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let breathe = sin(t * 2.6) * 1.8
                let walkBounce = (viewModel.action == .walking || viewModel.action == .chasing)
                    ? abs(sin(viewModel.walkPhase)) * (viewModel.species == .bunny || viewModel.species == .frog ? -10.0 : -6.0)
                    : 0
                let tailAngle = sin(t * (viewModel.action == .happy ? 10.0 : 3.2)) * (viewModel.action == .happy ? 20.0 : 10.0)
                let dangleTilt = viewModel.action == .dragging ? viewModel.dragTilt : 0

                ZStack {
                    if viewModel.action != .dragging {
                        Ellipse()
                            .fill(.black.opacity(0.18))
                            .frame(width: 68, height: 14)
                            .offset(y: 44)
                            .scaleEffect(x: 1.0 - abs(walkBounce) * 0.02, y: 1.0)
                    }

                    ZStack {
                        // Tail (species-specific)
                        tailView(tailAngle: tailAngle)

                        // Back paws
                        pawsView(t: t, isFront: false)

                        // Body
                        RoundedRectangle(cornerRadius: viewModel.species == .penguin ? 30 : 26, style: .continuous)
                            .fill(bodyColor)
                            .overlay(
                                RoundedRectangle(cornerRadius: viewModel.species == .penguin ? 30 : 26, style: .continuous)
                                    .stroke(outlineColor, lineWidth: 2.5)
                            )
                            .frame(width: viewModel.species == .penguin ? 58 : 62, height: viewModel.species == .penguin ? 56 : 50)
                            .offset(y: 18 + breathe * 0.4)

                        // Belly patch
                        Ellipse()
                            .fill(bellyColor)
                            .frame(width: viewModel.species == .penguin ? 38 : 34, height: viewModel.species == .penguin ? 38 : 28)
                            .offset(x: 4, y: 22 + breathe * 0.4)

                        // Penguin flippers
                        if viewModel.species == .penguin {
                            Capsule()
                                .fill(bodyColor)
                                .overlay(Capsule().stroke(outlineColor, lineWidth: 2))
                                .frame(width: 12, height: 26)
                                .rotationEffect(.degrees(viewModel.action == .happy ? -38 : 18))
                                .offset(x: -28, y: 18 + breathe * 0.4)

                            Capsule()
                                .fill(bodyColor)
                                .overlay(Capsule().stroke(outlineColor, lineWidth: 2))
                                .frame(width: 12, height: 26)
                                .rotationEffect(.degrees(viewModel.action == .happy ? 38 : -18))
                                .offset(x: 30, y: 18 + breathe * 0.4)
                        }

                        // Collar & bell (for cat, shiba, fox, bunny)
                        if viewModel.species != .penguin && viewModel.species != .frog {
                            Capsule()
                                .fill(viewModel.species.collarColor)
                                .frame(width: 44, height: 7)
                                .overlay(Capsule().stroke(outlineColor, lineWidth: 1.5))
                                .offset(x: 2, y: 4 + breathe * 0.5)

                            Circle()
                                .fill(Color(red: 1.0, green: 0.84, blue: 0.25))
                                .overlay(Circle().stroke(outlineColor, lineWidth: 1.4))
                                .frame(width: 10, height: 10)
                                .offset(x: 12, y: 8 + breathe * 0.5)
                        }

                        // Front paws
                        pawsView(t: t, isFront: true)

                        // Head
                        headView(breathe: breathe)
                            .offset(x: 4, y: (viewModel.species == .penguin ? -10 : -14) + breathe)
                    }
                    .scaleEffect(x: viewModel.facingRight ? 1 : -1, y: 1)
                    .scaleEffect(x: viewModel.squashScale.width, y: viewModel.squashScale.height)
                    .rotationEffect(.degrees(dangleTilt))
                    .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.72), value: dangleTilt)
                    .offset(y: walkBounce + (viewModel.action == .sleeping ? 8 : 0))
                }
            }
            .contentShape(Circle().scale(1.15))
            .onTapGesture {
                viewModel.pet()
            }
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { _ in
                        viewModel.beginDrag()
                        viewModel.updateDrag()
                    }
                    .onEnded { _ in
                        viewModel.endDrag()
                    }
            )
            .contextMenu {
                petContextMenu
            }
        }
        .frame(width: PetViewModel.windowSize.width, height: PetViewModel.windowSize.height)
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: viewModel.speechBubble)
    }

    // MARK: - Tail

    @ViewBuilder
    private func tailView(tailAngle: Double) -> some View {
        switch viewModel.species {
        case .cat, .fox:
            ZStack {
                CatTailShape()
                    .stroke(outlineColor, style: StrokeStyle(lineWidth: viewModel.species == .fox ? 14 : 10, lineCap: .round))
                    .frame(width: 34, height: 34)
                    .overlay(
                        CatTailShape()
                            .stroke(bodyColor, style: StrokeStyle(lineWidth: viewModel.species == .fox ? 10 : 6.5, lineCap: .round))
                    )
                if viewModel.species == .fox {
                    Circle()
                        .fill(bellyColor)
                        .frame(width: 9, height: 9)
                        .offset(x: -11, y: -11)
                }
            }
            .rotationEffect(.degrees(tailAngle), anchor: .bottomLeading)
            .offset(x: -26, y: 14)

        case .shiba:
            Circle()
                .fill(bodyColor)
                .overlay(Circle().stroke(outlineColor, lineWidth: 2.2))
                .frame(width: 20, height: 20)
                .overlay(
                    Circle()
                        .fill(bellyColor)
                        .frame(width: 10, height: 10)
                        .offset(x: -2, y: -2)
                )
                .rotationEffect(.degrees(tailAngle * 0.8))
                .offset(x: -28, y: 12)

        case .bunny:
            Circle()
                .fill(bellyColor)
                .overlay(Circle().stroke(outlineColor, lineWidth: 2))
                .frame(width: 18, height: 18)
                .offset(x: -28, y: 24)

        case .penguin, .frog:
            EmptyView()
        }
    }

    // MARK: - Head

    @ViewBuilder
    private func headView(breathe: CGFloat) -> some View {
        ZStack {
            // Ears or Frog eye bumps
            earsView

            // Head base
            Ellipse()
                .fill(bodyColor)
                .overlay(
                    Ellipse()
                        .stroke(outlineColor, lineWidth: 2.5)
                )
                .frame(width: viewModel.species == .frog ? 72 : 68, height: viewModel.species == .frog ? 48 : 54)

            // Species face markings (cheeks / mask)
            faceMarkings

            // Blush cheeks
            Ellipse()
                .fill(Color.pink.opacity(viewModel.action == .happy ? 0.55 : 0.32))
                .frame(width: 11, height: 6)
                .offset(x: -16, y: 7)

            Ellipse()
                .fill(Color.pink.opacity(viewModel.action == .happy ? 0.55 : 0.32))
                .frame(width: 11, height: 6)
                .offset(x: 22, y: 7)

            // Eyes
            if viewModel.species == .frog {
                HStack(spacing: 26) {
                    singleEye
                    singleEye
                }
                .offset(x: 2, y: -22)
            } else {
                HStack(spacing: 18) {
                    singleEye
                    singleEye
                }
                .offset(x: 4, y: -1)
            }

            // Nose & mouth
            mouthAndNoseView
                .offset(x: 4, y: viewModel.species == .frog ? 6 : 9)
        }
    }

    @ViewBuilder
    private var earsView: some View {
        switch viewModel.species {
        case .cat, .shiba, .fox:
            let earHeight: CGFloat = viewModel.species == .fox ? 27 : 22
            ZStack {
                pointedEar(height: earHeight)
                    .rotationEffect(.degrees(viewModel.earTwitch ? -18 : -10))
                    .offset(x: -20, y: -22)

                pointedEar(height: earHeight)
                    .rotationEffect(.degrees(viewModel.earTwitch ? 20 : 12))
                    .offset(x: 20, y: -22)
            }

        case .bunny:
            ZStack {
                bunnyEar
                    .rotationEffect(.degrees(viewModel.earTwitch ? -14 : -7))
                    .offset(x: -14, y: -34)

                bunnyEar
                    .rotationEffect(.degrees(viewModel.earTwitch ? 18 : 9))
                    .offset(x: 16, y: -34)
            }

        case .penguin:
            EmptyView()

        case .frog:
            HStack(spacing: 22) {
                Circle()
                    .fill(bodyColor)
                    .overlay(Circle().stroke(outlineColor, lineWidth: 2.4))
                    .frame(width: 22, height: 22)
                Circle()
                    .fill(bodyColor)
                    .overlay(Circle().stroke(outlineColor, lineWidth: 2.4))
                    .frame(width: 22, height: 22)
            }
            .offset(x: 2, y: -22)
        }
    }

    private func pointedEar(height: CGFloat) -> some View {
        ZStack {
            Triangle()
                .fill(bodyColor)
                .overlay(
                    Triangle()
                        .stroke(outlineColor, style: StrokeStyle(lineWidth: 2.4, lineJoin: .round))
                )
                .frame(width: 24, height: height)

            Triangle()
                .fill(viewModel.species.accentColor)
                .frame(width: 12, height: height * 0.5)
                .offset(y: 2)
        }
    }

    private var bunnyEar: some View {
        ZStack {
            Capsule()
                .fill(bodyColor)
                .overlay(Capsule().stroke(outlineColor, lineWidth: 2.4))
                .frame(width: 16, height: 38)

            Capsule()
                .fill(viewModel.species.accentColor)
                .frame(width: 8, height: 24)
                .offset(y: 2)
        }
    }

    @ViewBuilder
    private var faceMarkings: some View {
        switch viewModel.species {
        case .shiba, .fox:
            // Cream/white lower-face muzzle & cheeks
            Ellipse()
                .fill(bellyColor)
                .frame(width: 52, height: 26)
                .offset(x: 4, y: 12)
        case .penguin:
            // White face mask
            Ellipse()
                .fill(bellyColor)
                .frame(width: 50, height: 34)
                .offset(x: 4, y: 4)
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private var mouthAndNoseView: some View {
        switch viewModel.species {
        case .penguin:
            // Orange beak
            Triangle()
                .fill(viewModel.species.accentColor)
                .overlay(Triangle().stroke(outlineColor, lineWidth: 1.5))
                .frame(width: 13, height: 9)
                .rotationEffect(.degrees(180))
        case .frog:
            // Wide frog smile
            ArcEyeShape(upward: false)
                .stroke(outlineColor, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .frame(width: 22, height: 8)
        default:
            VStack(spacing: 1) {
                Triangle()
                    .fill(viewModel.species == .shiba || viewModel.species == .fox
                          ? outlineColor
                          : Color(red: 1.0, green: 0.55, blue: 0.62))
                    .frame(width: 7, height: 5)
                    .rotationEffect(.degrees(180))

                if viewModel.action == .eating {
                    Circle()
                        .fill(Color(red: 0.92, green: 0.42, blue: 0.48))
                        .frame(width: 8, height: 8)
                } else {
                    CatMouthShape()
                        .stroke(outlineColor, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                        .frame(width: 14, height: 5)
                }
            }
        }
    }

    @ViewBuilder
    private var singleEye: some View {
        if viewModel.action == .sleeping {
            ArcEyeShape(upward: false)
                .stroke(outlineColor, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .frame(width: 11, height: 6)
        } else if viewModel.action == .happy {
            ArcEyeShape(upward: true)
                .stroke(outlineColor, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                .frame(width: 11, height: 6)
        } else if viewModel.isBlinking {
            Capsule()
                .fill(outlineColor)
                .frame(width: 10, height: 2.4)
        } else if viewModel.action == .dragging {
            ZStack {
                Circle()
                    .fill(.white)
                    .overlay(Circle().stroke(outlineColor, lineWidth: 2))
                    .frame(width: 12, height: 12)
                Circle()
                    .fill(outlineColor)
                    .frame(width: 5, height: 5)
            }
        } else {
            ZStack(alignment: .topLeading) {
                Circle()
                    .fill(outlineColor)
                    .frame(width: 9.5, height: 10.5)
                Circle()
                    .fill(.white)
                    .frame(width: 3.5, height: 3.5)
                    .offset(x: 2, y: 1.8)
            }
        }
    }

    @ViewBuilder
    private func pawsView(t: TimeInterval, isFront: Bool) -> some View {
        let isMoving = viewModel.action == .walking || viewModel.action == .chasing
        let stride = isMoving ? sin(viewModel.walkPhase + (isFront ? 0 : .pi)) * 6 : 0
        let dangle = viewModel.action == .dragging ? sin(t * 14 + (isFront ? 0 : .pi)) * 5 : 0
        let yOffset: CGFloat = viewModel.action == .dragging ? 42 : 40
        let pawColor: Color = viewModel.species == .penguin ? viewModel.species.accentColor : bodyColor

        if viewModel.species == .penguin && !isFront {
            EmptyView()
        } else {
            HStack(spacing: isFront ? 20 : 28) {
                Capsule()
                    .fill(pawColor)
                    .overlay(Capsule().stroke(outlineColor, lineWidth: 2))
                    .frame(width: viewModel.species == .penguin ? 16 : 13, height: 10)
                    .offset(x: stride, y: dangle)

                Capsule()
                    .fill(pawColor)
                    .overlay(Capsule().stroke(outlineColor, lineWidth: 2))
                    .frame(width: viewModel.species == .penguin ? 16 : 13, height: 10)
                    .offset(x: -stride, y: -dangle)
            }
            .offset(x: isFront ? 6 : -2, y: yOffset)
            .opacity(viewModel.action == .sleeping ? 0 : 1)
        }
    }

    @ViewBuilder
    private var petContextMenu: some View {
        Button("Pet \(viewModel.species.defaultName) ♥") { viewModel.pet() }
        Button("Feed Treat \(viewModel.species.favoriteTreatSymbol)") { viewModel.feed() }
        Button("Chase Cursor 🖱️") { viewModel.startChasingCursor() }
        Button(viewModel.action == .sleeping ? "Wake Up ☀️" : "Take a Nap 💤") {
            viewModel.toggleSleep()
        }

        Divider()

        Menu("Switch Pet") {
            ForEach(PetSpecies.allCases) { species in
                Button {
                    viewModel.switchSpecies(to: species)
                } label: {
                    let title = "\(species.icon) \(species.defaultName) (\(species.rawValue))"
                    if viewModel.species == species {
                        Label(title, systemImage: "checkmark")
                    } else {
                        Text(title)
                    }
                }
            }
        }

        Menu("Spawn Another Pet") {
            ForEach(PetSpecies.allCases) { species in
                Button("\(species.icon) Add \(species.defaultName) (\(species.rawValue))") {
                    viewModel.spawnPetHandler?(species)
                }
            }
        }

        Menu("Change Skin") {
            ForEach(PetSkin.allCases) { skin in
                Button {
                    viewModel.skin = skin
                } label: {
                    if viewModel.skin == skin {
                        Label(skin.rawValue, systemImage: "checkmark")
                    } else {
                        Text(skin.rawValue)
                    }
                }
            }
        }

        Toggle("Wander Around", isOn: $viewModel.wanderEnabled)
        Toggle("Mute Pet Sounds", isOn: Binding(
            get: { PetSoundEngine.shared.isMuted },
            set: { PetSoundEngine.shared.isMuted = $0 }
        ))
        Button("Reset Position") { viewModel.resetPosition() }

        if viewModel.canRemoveSelf {
            Button("Send \(viewModel.species.defaultName) Home") {
                viewModel.removeSelfHandler?()
            }
        }

        Divider()

        Button("Quit DesktopPet") {
            NSApplication.shared.terminate(nil)
        }
    }
}

// MARK: - Custom Shapes

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct CatMouthShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.minY + 1),
            control: CGPoint(x: rect.width * 0.25, y: rect.maxY + 2)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rect.width * 0.75, y: rect.maxY + 2)
        )
        return path
    }
}

private struct ArcEyeShape: Shape {
    let upward: Bool
    func path(in rect: CGRect) -> Path {
        var path = Path()
        if upward {
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX, y: rect.maxY),
                control: CGPoint(x: rect.midX, y: rect.minY - 2)
            )
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX, y: rect.minY),
                control: CGPoint(x: rect.midX, y: rect.maxY + 2)
            )
        }
        return path
    }
}

private struct CatTailShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: rect.minX + 4, y: rect.minY + 4),
            control1: CGPoint(x: rect.minX + 6, y: rect.maxY),
            control2: CGPoint(x: rect.minX, y: rect.midY)
        )
        return path
    }
}
