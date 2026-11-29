import 'dart:async';

import 'package:chapter/model/book.dart';
import 'package:chapter/pages/search/cubit/search_cubit.dart';
import 'package:chapter/repositories/books/books_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Book _book(String title) => Book(
  title: title,
  author: 'Someone',
  coverColor: Colors.brown,
  status: ReadingStatus.toBeRead,
);

/// Lets each test decide when (and how) every call completes.
class _FakeBooks implements BooksRepository {
  final searches = <String, Completer<List<Book>>>{};
  final searchCalls = <String>[];
  Completer<List<Book>> popularCompleter = Completer();

  @override
  Future<List<Book>> search(String query) {
    searchCalls.add(query);
    return (searches[query] = Completer()).future;
  }

  @override
  Future<List<Book>> popular({int count = 3}) => popularCompleter.future;

  @override
  Future<Book?> findByIsbn(String isbn) => throw UnimplementedError();
}

void main() {
  late _FakeBooks books;
  late SearchCubit cubit;

  setUp(() {
    books = _FakeBooks();
    cubit = SearchCubit(books);
  });

  tearDown(() => cubit.close());

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  test('starts on the discover view with no popular books', () {
    expect(cubit.state, isA<SearchInitial>());
    expect((cubit.state as SearchInitial).popular, isEmpty);
  });

  test('loads popular books into the initial state', () async {
    books.popularCompleter.complete([_book('Circe')]);
    await flush();

    final state = cubit.state as SearchInitial;
    expect(state.popular.map((b) => b.title), ['Circe']);
  });

  test('a failed popular request leaves the initial state empty', () async {
    books.popularCompleter.completeError(BooksException('offline'));
    await flush();

    expect(cubit.state, isA<SearchInitial>());
    expect((cubit.state as SearchInitial).popular, isEmpty);
  });

  test('late popular results do not replace an active search', () async {
    final search = cubit.search('dune');
    books.popularCompleter.complete([_book('Circe')]);
    await flush();

    expect(cubit.state, isA<SearchLoading>());

    books.searches['dune']!.complete([_book('Dune')]);
    await search;
    expect(cubit.state, isA<SearchLoaded>());
  });

  test('search emits loading then the trimmed results', () async {
    final states = <SearchState>[];
    cubit.stream.listen(states.add);

    final future = cubit.search('  dune  ');
    books.searches['dune']!.complete([_book('Dune')]);
    await future;
    await flush();

    expect(books.searchCalls, ['dune']);
    expect(states, hasLength(2));
    expect(states[0], isA<SearchLoading>());
    final loaded = states[1] as SearchLoaded;
    expect(loaded.query, 'dune');
    expect(loaded.results.single.title, 'Dune');
  });

  test('an empty result list is a loaded state, not an error', () async {
    final future = cubit.search('zzzz');
    books.searches['zzzz']!.complete([]);
    await future;

    expect((cubit.state as SearchLoaded).results, isEmpty);
  });

  test('blank queries reset to the initial state without a request', () async {
    await cubit.search('   ');

    expect(cubit.state, isA<SearchInitial>());
    expect(books.searchCalls, isEmpty);
  });

  test('a BooksException message is shown as the error', () async {
    final future = cubit.search('dune');
    books.searches['dune']!.completeError(BooksException('Quota reached.'));
    await future;

    expect((cubit.state as SearchError).message, 'Quota reached.');
  });

  test('an unexpected error becomes a generic message', () async {
    final future = cubit.search('dune');
    books.searches['dune']!.completeError(StateError('boom'));
    await future;

    expect(
      (cubit.state as SearchError).message,
      'Something went wrong. Try again.',
    );
  });

  test('out-of-order responses are dropped', () async {
    final first = cubit.search('du');
    final second = cubit.search('dune');

    books.searches['dune']!.complete([_book('Dune')]);
    await second;
    books.searches['du']!.complete([_book('Duma Key')]);
    await first;

    final loaded = cubit.state as SearchLoaded;
    expect(loaded.query, 'dune');
    expect(loaded.results.single.title, 'Dune');
  });

  test('clear cancels an in-flight search and keeps popular books', () async {
    books.popularCompleter.complete([_book('Circe')]);
    await flush();

    final future = cubit.search('dune');
    cubit.clear();
    books.searches['dune']!.complete([_book('Dune')]);
    await future;

    final state = cubit.state as SearchInitial;
    expect(state.popular.map((b) => b.title), ['Circe']);
  });
}
