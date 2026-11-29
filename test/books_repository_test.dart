import 'dart:convert';

import 'package:chapter/repositories/books/books_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _sampleBody = {
  'totalItems': 2,
  'items': [
    {
      'id': 'abc123',
      'volumeInfo': {
        'title': 'Piranesi',
        'authors': ['Susanna Clarke'],
        'publishedDate': '2020-09-15',
        'pageCount': 272,
        'description': '<p>Piranesi lives in the House.</p><br>An &amp; more.',
        'categories': ['Fiction / Fantasy / Literary'],
        'industryIdentifiers': [
          {'type': 'ISBN_10', 'identifier': '163557563X'},
          {'type': 'ISBN_13', 'identifier': '9781635575637'},
        ],
      },
    },
    {
      'id': 'nodata',
      'volumeInfo': {
        'authors': ['No Title'],
      },
    },
  ],
};

void main() {
  test('parses volumes, skips ones without a title', () async {
    late Uri requested;
    final repo = GoogleBooksRepository(
      apiKey: 'test-key',
      client: MockClient((request) async {
        requested = request.url;
        return http.Response(jsonEncode(_sampleBody), 200);
      }),
    );

    final results = await repo.search('piranesi');

    expect(results, hasLength(1));
    final book = results.single;
    expect(book.title, 'Piranesi');
    expect(book.author, 'Susanna Clarke');
    expect(book.year, 2020);
    expect(book.pages, 272);
    expect(book.isbn, '9781635575637'); // ISBN-13 preferred
    expect(book.tags, ['Fiction', 'Fantasy', 'Literary']);
    expect(book.about, contains('Piranesi lives in the House.'));
    expect(book.about, isNot(contains('<p>')));
    expect(book.about, contains('An & more.'));
    expect(requested.queryParameters['q'], 'piranesi');
    expect(requested.queryParameters['key'], 'test-key');
  });

  test('ISBN-looking queries use the isbn: operator', () async {
    late Uri requested;
    final repo = GoogleBooksRepository(
      apiKey: '',
      client: MockClient((request) async {
        requested = request.url;
        return http.Response(jsonEncode(_sampleBody), 200);
      }),
    );

    await repo.search('978-1-63557-563-7');
    expect(requested.queryParameters['q'], 'isbn:9781635575637');
    expect(requested.queryParameters.containsKey('key'), isFalse);
  });

  test('findByIsbn returns null when nothing is found', () async {
    final repo = GoogleBooksRepository(
      client: MockClient(
        (_) async => http.Response(jsonEncode({'totalItems': 0}), 200),
      ),
    );
    expect(await repo.findByIsbn('9781635575637'), isNull);
  });

  test('maps quota and network errors to friendly messages', () async {
    final quota = GoogleBooksRepository(
      apiKey: '',
      client: MockClient((_) async => http.Response('{}', 429)),
    );
    expect(
      quota.search('x'),
      throwsA(
        isA<BooksException>().having(
          (e) => e.message,
          'message',
          contains('API key'),
        ),
      ),
    );

    final offline = GoogleBooksRepository(
      client: MockClient((_) async => throw http.ClientException('boom')),
    );
    expect(
      offline.search('x'),
      throwsA(
        isA<BooksException>().having(
          (e) => e.message,
          'message',
          contains('Network'),
        ),
      ),
    );
  });

  test('rejects an invalid ISBN', () {
    final repo = GoogleBooksRepository(
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    expect(repo.findByIsbn('12345'), throwsA(isA<BooksException>()));
  });

  test('popular queries fiction and keeps the first authored books', () async {
    late Uri requested;
    Map<String, dynamic> item(
      String id,
      String title, {
      List<String>? authors,
    }) => {
      'id': id,
      'volumeInfo': {'title': title, 'authors': ?authors},
    };
    final repo = GoogleBooksRepository(
      apiKey: '',
      client: MockClient((request) async {
        requested = request.url;
        return http.Response(
          jsonEncode({
            'items': [
              item('1', 'No Author'),
              item('2', 'Circe', authors: ['Madeline Miller']),
              item('3', 'Piranesi', authors: ['Susanna Clarke']),
              item('4', 'Dune', authors: ['Frank Herbert']),
              item('5', 'Emma', authors: ['Jane Austen']),
            ],
          }),
          200,
        );
      }),
    );

    final results = await repo.popular();

    expect(requested.queryParameters['q'], 'subject:fiction');
    expect(results.map((b) => b.title), ['Circe', 'Piranesi', 'Dune']);
    expect(await repo.popular(count: 1), hasLength(1));
  });

  test('popular surfaces request failures as BooksException', () async {
    final repo = GoogleBooksRepository(
      apiKey: '',
      client: MockClient((_) async => http.Response('', 500)),
    );

    expect(repo.popular(), throwsA(isA<BooksException>()));
  });
}
