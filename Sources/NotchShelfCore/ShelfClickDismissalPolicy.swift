public enum ShelfClickDismissalPolicy {
    public static func shouldCloseShelf(isShelfVisible: Bool, clickIsInsideShelf: Bool) -> Bool {
        isShelfVisible && !clickIsInsideShelf
    }
}
