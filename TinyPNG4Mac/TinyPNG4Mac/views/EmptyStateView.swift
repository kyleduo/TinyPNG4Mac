//
//  EmptyStateView.swift
//  TinyPNG4Mac
//
//  Created by Kiro on 2024/12/15.
//

import SwiftUI

struct EmptyStateView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.16), style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
                .padding()

            VStack(spacing: 16) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)

                VStack(spacing: 8) {
                    Text("拖拽图片或目录开始")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)

                    Text("支持 WebP, PNG 和 JPEG 图片")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    FeatureBadge(icon: "bolt.fill", text: "快速压缩")
                    FeatureBadge(icon: "shield.fill", text: "保持质量")
                    FeatureBadge(icon: "folder.fill", text: "批量处理")
                }
                .padding(.top, 8)
            }
        }
    }
}

struct FeatureBadge: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color.accentColor)

            Text(text)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    EmptyStateView()
        .frame(width: 360, height: 360)
        .background(.regularMaterial)
}
