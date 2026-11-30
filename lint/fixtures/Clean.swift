// Nothing here may be flagged by lint/consumer.swiftlint.yml.
import SharedUI
import SwiftUI

struct Clean: View {
    var body: some View {
        VStack(spacing: Space.s) {
            Text("Title").textRole(.title).foregroundStyle(ThemeColor.text)
            Text("Body").font(.body).foregroundStyle(ThemeColor.dim)
            Text("Serif").font(.custom("Literata", size: 22, relativeTo: .title2))
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(ThemeColor.card)
            Text("Color(red: in a string is fine").foregroundStyle(Color.primary)
        }
    }
}
