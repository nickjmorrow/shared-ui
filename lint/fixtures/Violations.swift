// Each line marked `// expect` must be flagged by lint/consumer.swiftlint.yml. scripts/check counts them.
import SwiftUI

struct Violations: View {
    @State private var count = 0
    var body: some View {
        VStack {
            Text("a").foregroundStyle(Color(red: 0.2, green: 0.1, blue: 0.1)) // expect
            Text("b").foregroundStyle(Color(hex: 0x140A0C)) // expect
            Text("c").foregroundStyle(Color(white: 0.5)) // expect
            Text("d").foregroundStyle(Color(.sRGB, red: 1, green: 0, blue: 0)) // expect
            Text("e").font(.system(size: 13)) // expect
            Text("f").font(Font.system(size: 13, weight: .bold)) // expect
            Text("g").font(.custom("Baskerville", size: 18)) // expect
            RoundedRectangle(cornerRadius: 12).fill(.red) // expect
            Text("h").foregroundColor(.red) // expect
            Text("i").background(.red).cornerRadius(Radius.card) // expect
            NavigationView { Text("j") } // expect
            TabView { Text("k").tabItem { Label("K", systemImage: "k.circle") } } // expect
            Text("l").onChange(of: count) { newValue in print(newValue) } // expect
            Text("m").task { try? await Task.sleep(nanoseconds: 1_000_000_000) } // expect
        }
    }
}
