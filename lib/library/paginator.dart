class PaginatorLoadResult<T> {
  final List<T> data;
  final int currentPage;
  final int totalPage;

  PaginatorLoadResult({
    required this.data,
    required this.currentPage,
    required this.totalPage,
  });
}

typedef PaginatorLoad<T> = Future<PaginatorLoadResult<T>> Function(int);

class Paginator<T> {
  final _data = <T>[];
  var _currentPage = 0;
  var _totalPage = 1;
  var _isLoadingInProgress = false;
  var _generation = 0;
  Future<void>? _loadingFuture;
  final PaginatorLoad<T> load;

  List<T> get data => _data;

  Paginator(this.load);

  Future<void> loadNextMoviesPage() {
    if (_isLoadingInProgress || _currentPage >= _totalPage) return Future.value();
    _isLoadingInProgress = true;
    final generation = _generation;
    final nextPage = _currentPage + 1;
    final future = _loadNextPage(nextPage, generation);
    _loadingFuture = future;
    return future;
  }

  Future<void> _loadNextPage(int nextPage, int generation) async {
    try {
      final result = await load(nextPage);
      if (generation == _generation) {
        _data.addAll(result.data);
        _currentPage = result.currentPage;
        _totalPage = result.totalPage;
      }
    } catch (_) {
      // Keep existing items and allow retrying on the next call.
    } finally {
      _isLoadingInProgress = false;
      _loadingFuture = null;
    }
  }

  Future<void> reset() async {
    _generation++;
    _currentPage = 0;
    _totalPage = 1;
    _data.clear();
    final pending = _loadingFuture;
    if (pending != null) await pending;
    await loadNextMoviesPage();
  }
}
