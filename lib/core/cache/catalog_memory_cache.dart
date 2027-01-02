import 'dart:collection';

class _CacheEntry<T> {
  const _CacheEntry(this.value, this.expiresAt);

  final T value;
  final DateTime expiresAt;
}

/// Lightweight in-memory TTL + LRU cache strictly for PUBLIC catalog responses
/// (`/api/foods`, `/api/discover`).
///
/// SECURITY: Never store auth tokens, `/api/auth/*`, `/api/meals`, `/api/coach`,
/// `/api/weight`, `/api/subscriptions/*`, or private `/api/media/*` data here.
class CatalogMemoryCache<T> {
  CatalogMemoryCache({
    this.ttl = const Duration(minutes: 3),
    this.maxEntries = 50,
    DateTime Function()? clock,
  })  : assert(maxEntries > 0, 'maxEntries must be positive'),
        _now = clock ?? DateTime.now;

  final Duration ttl;
  final int maxEntries;
  final DateTime Function() _now;
  final LinkedHashMap<String, _CacheEntry<T>> _entries =
      LinkedHashMap<String, _CacheEntry<T>>();

  int get length => _entries.length;

  T? get(String key) {
    final entry = _entries.remove(key);
    if (entry == null) return null;
    if (_now().isAfter(entry.expiresAt)) {
      return null;
    }
    // Touch entry to preserve LRU ordering.
    _entries[key] = entry;
    return entry.value;
  }

  void set(String key, T value) {
    _entries.remove(key);
    _entries[key] = _CacheEntry<T>(value, _now().add(ttl));
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  void clear() {
    _entries.clear();
  }
}
