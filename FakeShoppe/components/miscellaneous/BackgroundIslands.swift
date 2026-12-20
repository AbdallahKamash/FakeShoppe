//
//  Background Islands.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 8/12/2025.
//

import SwiftUI

struct BackgroundIslands: View {
    let count: Int

    @State private var islands: [IslandConfig]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How often the islands pick a new target. Each drift takes longer than this,
    /// so a new target arrives mid-move and the motion never stops.
    private static let retargetInterval: Duration = .seconds(8)

    struct IslandConfig: Identifiable {
        let id = UUID()
        var offsetX: CGFloat
        var offsetY: CGFloat
        let rotation: Angle
        let size: CGSize
        let color: Color
        /// Fixed per island, so the animation doesn't change on every render.
        let driftDuration: Double

        func withNewRandomOffset() -> IslandConfig {
            IslandConfig(
                offsetX: .random(in: -200...200),
                offsetY: .random(in: -500...500),
                rotation: rotation,
                size: size,
                color: color,
                driftDuration: driftDuration
            )
        }
    }

    init(count: Int) {
        self.count = count
        self._islands = State(initialValue: (0..<count).map { _ in
            IslandConfig(
                offsetX: .random(in: -200...200),
                offsetY: .random(in: -500...500),
                rotation: .degrees(.random(in: 0...360)),
                size: CGSize(
                    width: .random(in: 300...400),
                    height: .random(in: 300...400),
                ),
                color: Bool.random() ? .brandSecondary.opacity(0.3) : .brandPrimary.opacity(0.3),
                driftDuration: .random(in: 20...40)
            )
        })
    }

    var body: some View {
        ZStack {
            ForEach(islands) { island in
                Image("island-1")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: island.size.width, height: island.size.height)
                    .foregroundStyle(island.color)
                    .rotationEffect(island.rotation)
                    .offset(x: island.offsetX, y: island.offsetY)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        // .task is cancelled when the view disappears, so the loop stops with the screen.
        .task(id: reduceMotion) {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                for index in islands.indices {
                    withAnimation(.smooth(duration: islands[index].driftDuration)) {
                        islands[index] = islands[index].withNewRandomOffset()
                    }
                }
                try? await Task.sleep(for: Self.retargetInterval)
            }
        }
    }
}

#Preview {
    BackgroundIslands(count: 3)
}
