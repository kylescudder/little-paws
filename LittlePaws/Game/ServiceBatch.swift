/// Settled ordinary orders. The scene can replay these without querying current stock,
/// touching the wallet, or mistaking a reader's refill for a new arrival.
struct ServiceBatch: Codable, Equatable, Sendable {
    let tick: Int
    let recipeID: String?
    let served: Int
    let missed: Int
    /// Nil for batches without a named guest, including older saves.
    var neighbourServed: Bool?
    var pastry: Bool { recipeID.flatMap(Recipe.find).map { !$0.isDrink } ?? false }
}
