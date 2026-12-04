import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/core/utils/fuzzy_search.dart';

typedef Item = ({String title, String name, String phone, String body});

void main() {
  const items = <Item>[
    (
      title: 'App crashes on save',
      name: 'Priya Shetty',
      phone: '9876543210',
      body: 'Tapping save closes the app.',
    ),
    (
      title: 'Login button misaligned',
      name: 'Rahul Nair',
      phone: '9123456780',
      body: 'The Google button overlaps the text on small phones.',
    ),
    (
      title: 'Slow loading of reports',
      name: 'Anjali Rao',
      phone: '9988776655',
      body: 'Reports take 20 seconds; sometimes the app crashes.',
    ),
  ];

  List<String> search(String q) => FuzzySearch.rank<Item>(
    q,
    items,
    (i) => [
      SearchField(i.title, weight: 3),
      SearchField(i.name, weight: 2.5),
      SearchField(i.phone, weight: 1.5),
      SearchField(i.body),
    ],
  ).map((i) => i.name).toList();

  test('empty query returns everything in order', () {
    expect(search('  '), ['Priya Shetty', 'Rahul Nair', 'Anjali Rao']);
  });

  test('typos still match', () {
    expect(search('pryia'), ['Priya Shetty']); // swapped letters
    expect(search('rahil'), ['Rahul Nair']); // one wrong letter
    expect(search('misalinged'), ['Rahul Nair']);
  });

  test('letters in order match ("crsh" -> crash)', () {
    expect(search('crsh').first, 'Priya Shetty');
  });

  test('prefixes match', () {
    expect(search('anj'), ['Anjali Rao']);
  });

  test('a match in the title ranks above one in the description', () {
    expect(search('crash'), ['Priya Shetty', 'Anjali Rao']);
  });

  test('every word must match something', () {
    expect(search('crash priya'), ['Priya Shetty']);
    expect(search('crash rahul'), isEmpty);
  });

  test('phone digits match with or without spaces', () {
    expect(search('98765'), ['Priya Shetty']);
    expect(search('+91 98765 43210'), ['Priya Shetty']);
  });

  test('unrelated words match nothing', () {
    expect(search('zebra'), isEmpty);
  });

  test('distance counts a neighbour swap as one edit', () {
    expect(FuzzySearch.distance('pryia', 'priya'), 1);
    expect(FuzzySearch.distance('kitten', 'sitting'), 3);
  });
}
