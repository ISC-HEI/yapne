/// A multiset.
public struct Multiset<Element: Hashable>: Hashable {

  /// A collection enumerating the distinct elements contained in a multiset, each of which paired
  /// with its number of occurrences.
  public typealias ElementsAndCount = [Element: Int]

  /// A collection enumerating the distinct elements contained in a multiset.
  public typealias DistinctElements = ElementsAndCount.Keys

  /// A table mapping each element in the multiset to the number of its occurrences.
  ///
  /// - Invariant: if `elements[e]` is assigned, then it is greater than 0.
  private var elements: ElementsAndCount

  /// Creates an empty instance.
  public init() {
    self.elements = [:]
  }

  /// Creates an instance containing `elements`.
  public init<S: Sequence<Element>>(_ elements: S) {
    self.elements = elements.reduce(into: [:]) { (xs, x) in
      xs[x, default: 0] += 1
    }
  }

  /// The distinct elements contained in `self` together with their number of occurrences.
  public var elementsAndCount: ElementsAndCount {
    elements
  }

  /// The distinct elements contained in `self`.
  public var distinctElements: DistinctElements {
    elements.keys
  }

  /// `true` iff `self` is empty.
  ///
  /// - Complexity: O(1).
  public var isEmpty: Bool {
    elements.isEmpty
  }

  /// The number of elements in `self`.
  ///
  /// - Complexity: O(*n*) where *n* is the length of `self`.
  public var count: Int {
    elements.values.reduce(0, +)
  }

  /// Returns `true` iff `self` contains at least one occurrence of `element`.
  public func contains(_ element: Element) -> Bool {
    elements[element] != nil
  }

  /// Returns the number of occurrences of `element` in `self`.
  public func occurrences(_ element: Element) -> Int {
    elements[element, default: 0]
  }

  /// Inserts `count` instances of `element` into `self` and returns the number of occurrences of
  /// `element` in `self` after the insertion.
  ///
  /// If `count` is negative, then the method removes up to `-count` elements from `self`.
  @discardableResult
  public mutating func insert(_ element: Element, count: Int = 1) -> Int {
    modify(&elements[element]) { (current) in
      var next = current ?? 0
      defer { current = (next <= 0) ? nil : next }

      if count < 0 {
        next = Swift.max(next - count, 0)
      } else if count > 0 {
        next = next + count
      }

      return next
    }
  }

  /// Removes up to `count` instances of `element` from `self` and returns the number of elements
  /// that were removed.
  ///
  /// - Requires: `count` is nonnegative.
  @discardableResult
  public mutating func remove(_ element: Element, count: Int = 1) -> Int {
    precondition(count >= 0, "invalid number of elements to remove")
    return modify(&elements[element]) { (current) in
      if let k = current {
        if k > count {
          current = k - count
          return count
        } else {
          current = nil
          return k
        }
      } else {
        return 0
      }
    }
  }

  /// Removes all elements in `self`, preserving the underlying buffer if `keepCapacity` is `true`.
  public mutating func removeAll(keepingCapacity keepCapacity: Bool = false) {
    elements.removeAll(keepingCapacity: keepCapacity)
  }

  /// Returns a multiset containing the elements that are in `self` and/or `other`.
  ///
  /// - Complexity: O(*n*) where *n* is the length of `other`.
  public func union(_ other: Self) -> Self {
    var result = self
    for (k, a) in other.elements {
      result.elements[k, default: 0] += a
    }
    return result
  }

  /// Returns a multiset containing the elements that are common to `self` and `other`.
  ///
  /// - Complexity: O(*n*) where *n* is the length of `self`.
  public func intersection(_ other: Self) -> Self {
    var result = Self()
    for (k, a) in self.elements {
      if let b = other.elements[k] {
        result.elements[k] = Swift.min(a, b)
      }
    }
    return result
  }

}

extension Multiset: Sendable where Element: Sendable {}

extension Multiset: ExpressibleByArrayLiteral {

  public init(arrayLiteral elements: Element...) {
    self.init(elements)
  }

}

extension Multiset: Collection {

  /// An index in a multiset.
  public struct Index: Comparable {

    /// A key in `Multiset.elements`.
    fileprivate let element: Dictionary<Element, Int>.Index

    /// A counter of occurrences.
    fileprivate let occurrence: Int

    public static func < (lhs: Self, rhs: Self) -> Bool {
      if lhs.element == rhs.element {
        return lhs.occurrence < rhs.occurrence
      } else {
        return lhs.element < rhs.element
      }
    }

  }

  public var startIndex: Index {
    .init(element: elements.startIndex, occurrence: 0)
  }

  public var endIndex: Index {
    .init(element: elements.endIndex, occurrence: 0)
  }

  public func index(after i: Index) -> Index {
    if (i.occurrence + 1) < elements[i.element].value {
      return .init(element: elements.endIndex, occurrence: i.occurrence + 1)
    } else {
      return .init(element: elements.index(after: i.element), occurrence: 0)
    }
  }

  public subscript(i: Index) -> Element {
    elements[i.element].key
  }

}

extension Multiset: CustomStringConvertible {

  public var description: String {
    let contents = elements.map { (k, v) in
      if v > 1 { "\(v) x \(k)" } else { "\(k)" }
    }
    return "[\(list: contents)]"
  }

}
