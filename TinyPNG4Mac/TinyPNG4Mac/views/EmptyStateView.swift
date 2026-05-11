//
//  EmptyStateView.swift
//  TinyPNG4Mac
//
//  Created by Kiro on 2024/12/15.
//

import SwiftUI

struct EmptyStateView: View {
    @State private var isAnimating = false
    @State private var pulseAnimation = false
    
    var body: some View {
        ZStack {
            // 背景虚线边框
            RoundedRectangle(cornerRadius: 12)
                .stroke(style: StrokeStyle(
                    lineWidth: 2,
                    dash: [6, 3]
                ))
                .foregroundColor(Color.white.opacity(pulseAnimation ? 0.2 : 0.1))
                .padding()
                .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: pulseAnimation)
            
            VStack(spacing: 16) {
                // 图标动画
                ZStack {
                    Image(systemName: "photo.on.rectangle.angled")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(Color("textCaption"))
                        .frame(width: 60, height: 60)
                        .scaleEffect(isAnimating ? 1.05 : 1.0)
                        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: isAnimating)
                    
                    // 添加一个微妙的光晕效果
                    Image(systemName: "photo.on.rectangle.angled")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(Color("textCaption").opacity(0.3))
                        .frame(width: 65, height: 65)
                        .blur(radius: 3)
                        .scaleEffect(isAnimating ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: isAnimating)
                }
                .padding(.bottom, 8)
                
                VStack(spacing: 8) {
                    Text("拖拽图片或目录开始")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color("textBody"))
                    
                    Text("支持 WebP, PNG 和 JPEG 图片")
                        .font(.system(size: 12))
                        .foregroundStyle(Color("textSecondary"))
                }
                
                // 添加快捷提示
                HStack(spacing: 12) {
                    FeatureBadge(icon: "bolt.fill", text: "快速压缩")
                    FeatureBadge(icon: "shield.fill", text: "保持质量")
                    FeatureBadge(icon: "folder.fill", text: "批量处理")
                }
                .padding(.top, 8)
            }
        }
        .onAppear {
            isAnimating = true
            pulseAnimation = true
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
                .foregroundStyle(Color("textGreen"))
            
            Text(text)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color("textSecondary"))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.05))
        )
    }
}

#Preview {
    EmptyStateView()
        .frame(width: 360, height: 360)
        .background(Color("mainViewBackground"))
}