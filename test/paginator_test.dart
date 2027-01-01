import 'dart:async';

import 'package:comics_db_app/library/paginator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loadNextMoviesPage works without reset and stops at totalPage', () async {
    final requestedPages = <int>[];
    final paginator = Paginator<String>((page) async {
      requestedPages.add(page);
      return PaginatorLoadResult(
        data: ['item$page'],
        currentPage: page,
        totalPage: 2,
      );
    });

    await paginator.loadNextMoviesPage();
    await paginator.loadNextMoviesPage();
    await paginator.loadNextMoviesPage();

    expect(requestedPages, [1, 2]);
    expect(paginator.data, ['item1', 'item2']);
  });

  test('reset during active load discards stale data and loads first page', () async {
    final requestedPages = <int>[];
    final firstCompleter = Completer<PaginatorLoadResult<String>>();
    final paginator = Paginator<String>((page) {
      requestedPages.add(page);
      if (requestedPages.length == 1) return firstCompleter.future;
      return Future.value(
        PaginatorLoadResult(data: ['fresh$page'], currentPage: page, totalPage: 3),
      );
    });

    final initialLoad = paginator.loadNextMoviesPage();
    final resetFuture = paginator.reset();

    firstCompleter.complete(
      PaginatorLoadResult(data: ['stale1'], currentPage: 1, totalPage: 5),
    );
    await Future.wait([initialLoad, resetFuture]);

    expect(requestedPages, [1, 1]);
    expect(paginator.data, ['fresh1']);

    await paginator.loadNextMoviesPage();
    expect(paginator.data, ['fresh1', 'fresh2']);
  });

  test('loadNextMoviesPage continues working after load error', () async {
    var calls = 0;
    final paginator = Paginator<String>((page) async {
      calls++;
      if (calls == 1) throw Exception('network');
      return PaginatorLoadResult(data: ['ok'], currentPage: page, totalPage: 1);
    });

    await paginator.loadNextMoviesPage();
    await paginator.loadNextMoviesPage();

    expect(calls, 2);
    expect(paginator.data, ['ok']);
  });
}
