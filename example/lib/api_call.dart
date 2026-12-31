import 'dart:convert';

import 'package:example/user_model.dart';
import 'package:http/http.dart' as http;
import 'package:number_paginated_list/number_paginated_list.dart';

Future<List<Post>> fetchPosts({int limit = 100}) async {
  final response = await http.get(
    Uri.parse('https://jsonplaceholder.typicode.com/posts?_limit=$limit'),
  );

  if (response.statusCode == 200) {
    final List<dynamic> data = jsonDecode(response.body);
    return data.map((e) => Post.fromJson(e)).toList();
  } else {
    throw Exception('Error al cargar posts: Código ${response.statusCode}');
  }
}

/// Fetches one page. This API counts pages from one and sends the total in a
/// header.
Future<PageResult<Post>> fetchPostsPage(int page, int limit) async {
  final response = await http.get(
    Uri.parse(
      'https://jsonplaceholder.typicode.com/posts'
      '?_page=${page + 1}&_limit=$limit',
    ),
  );
  if (response.statusCode != 200) {
    throw Exception('Could not load posts: ${response.statusCode}');
  }

  final List<dynamic> data = jsonDecode(response.body);
  return PageResult(
    items: data.map((e) => Post.fromJson(e)).toList(),
    totalItems: int.parse(response.headers['x-total-count']!),
  );
}
