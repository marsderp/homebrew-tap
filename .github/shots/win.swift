// Prints "<id> <x> <y> <w> <h>" of Nidi's largest on-screen window (points).
import CoreGraphics
let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]
var best: (Int, CGRect)? = nil
for w in list where (w[kCGWindowOwnerName as String] as? String) == "Nidi" && (w[kCGWindowLayer as String] as? Int) == 0 {
  let b = CGRect(dictionaryRepresentation: w[kCGWindowBounds as String] as! CFDictionary)!
  if best == nil || b.width * b.height > best!.1.width * best!.1.height { best = (w[kCGWindowNumber as String] as! Int, b) }
}
if let (id, b) = best { print(id, Int(b.minX), Int(b.minY), Int(b.width), Int(b.height)) } else { print("none") }
