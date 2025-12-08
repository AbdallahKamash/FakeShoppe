//
//  Background Islands.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 8/12/2025.
//

import SwiftUI
import Combine

struct BackgroundIslands: View {
    let count: Int

    @State private var islands: [IslandConfig]

    struct IslandConfig: Identifiable {
        let id = UUID()
        var offsetX: CGFloat
        var offsetY: CGFloat
        let rotation: Angle
        let size: CGSize
        let color: Color

        func withNewRandomOffset() -> IslandConfig {
            IslandConfig(
                offsetX: .random(in: -200...200),
                offsetY: .random(in: -500...500),
                rotation: rotation,
                size: size,
                color: color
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
                color: Bool.random() ? .blueIce.opacity(0.75) : .bluePure.opacity(0.6)
            )
        })
    }

    var body: some View {
        ZStack {
            ForEach(islands.indices, id: \.self) { index in
                let island = islands[index]

                Image("island-1")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: island.size.width, height: island.size.height)
                    .foregroundStyle(island.color)
                    .rotationEffect(island.rotation)
                    .offset(x: island.offsetX, y: island.offsetY)
                    .animation(
                        .smooth(duration: Double.random(in: 50...100)),
                        value: island.offsetX
                    )
                    .animation(
                        .smooth(duration: Double.random(in: 50...100)),
                        value: island.offsetY
                    )
            }
        }.ignoresSafeArea()
        .onAppear {
            startSlowRandomMovement()
        }
    }

    private func startSlowRandomMovement() {
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            for index in islands.indices {
                islands[index] = islands[index].withNewRandomOffset()
            }
        }
    }
}

#Preview {
    BackgroundIslands(count: 3)
}
