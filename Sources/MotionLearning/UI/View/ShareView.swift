//
//  ShareView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 02.04.23.
//

import SwiftUI

#if os(iOS)
  import UIKit

  struct ShareView: UIViewControllerRepresentable {
    let activityItems: [Any]
    var applicationActivities: [UIActivity]?
    var title: String?

    func makeUIViewController(context: Context) -> UIActivityViewController {
      let controller = UIActivityViewController(
        activityItems: activityItems, applicationActivities: applicationActivities)
      controller.title = title
      return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
    }
  }
#else
  struct ShareView: View {
    let activityItems: [Any]
    var applicationActivities: [Any]? = nil
    var title: String? = nil

    var body: some View {
      Text(title ?? "Share not available on this platform.")
    }
  }
#endif
