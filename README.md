# NumberPaginatedList

[![pub package](https://img.shields.io/pub/v/number_paginated_list.svg)](https://pub.dev/packages/number_paginated_list)
[![analysis](https://github.com/RichardM20/number_paginated/workflows/analysis/badge.svg)](https://github.com/RichardM20/number_paginated/actions)
[![demo](https://img.shields.io/badge/web-online-blue)](https://richardm20.github.io/number_paginated/)

Connect numbered pages to your API. You write the function that fetches one page and draw your rows. The package takes care of the rest: which page to ask for, what to show while it loads, errors, page sizes and going back without waiting.

It is made for admin panels, catalogs and any screen where people need to know where they are and jump to page 7, which infinite scroll does not allow.

<p align="center">
  <img src="https://github.com/RichardM20/number_paginated/raw/main/screenshots/orders.gif" width="600" alt="A table of orders that changes page, ships an order, shows more rows and searches" />
</p>

Try it in the [web demo](https://richardm20.github.io/number_paginated/), or read the [code of this table](https://github.com/RichardM20/number_paginated/blob/main/example/lib/orders_page.dart).

## Install

```sh
flutter pub add number_paginated_list
```

```dart
import 'package:number_paginated_list/number_paginated_list.dart';
```

It needs Flutter 3.29.2 or later, and works on Android, iOS, web, Windows, macOS and Linux.

## Start with a list in memory

Give it the data, how many items go on each page, and how to draw one. This is a complete app:

```dart
import 'package:flutter/material.dart';
import 'package:number_paginated_list/number_paginated_list.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: NumberPaginated<String>.listView(
          properties: NumberPaginatedProps(
            data: List.generate(100, (i) => 'Item $i'),
            limit: 10,
            itemBuilder: (context, index, item) => ListTile(title: Text(item)),
          ),
        ),
      ),
    ),
  );
}
```

For a grid, use `NumberPaginated.gridView` with the same properties.

## A table connected to an API

```dart
final controller = NumberPaginatedController(); // Dispose it with your State.

NumberPaginated<Order>.custom(
  source: PageSource.pages(
    (page, limit) async {
      final response = await api.orders(page: page, limit: limit, text: search);
      return PageResult(items: response.orders, totalItems: response.total);
    },
    refreshKey: search, // A new search starts again from the first page.
    cachedPages: 5,     // Going back does not fetch again.
  ),
  limit: 10,
  paginatorController: controller,
  paginatorOptions: const PaginatorOptions(
    pageSizes: [10, 25, 50],
    showRange: true, // "21-30 of 340", in the language of the app.
  ),
  builder: (context, state) => SingleChildScrollView(
    child: DataTable(
      columns: const [
        DataColumn(label: Text('Order')),
        DataColumn(label: Text('Customer')),
      ],
      rows: [
        for (final order in state.items)
          DataRow(cells: [
            DataCell(Text('${order.id}')),
            DataCell(Text(order.customer)),
          ]),
      ],
    ),
  ),
);

// After editing a row, load it again without leaving the page:
await controller.refresh();
```

## What it solves

| You need | Use |
| --- | --- |
| Rows that do not disappear while the next page loads | Nothing, it is the default with paged data. Change the look with `reloadingBuilder`. |
| Going back without waiting | `cachedPages` |
| The next page ready before it is asked for | `prefetchNextPage` |
| Letting people choose how many rows they see | `PaginatorOptions.pageSizes` |
| Showing "21-40 of 340" | `PaginatorOptions.showRange` |
| Updating after an edit without losing the page | `NumberPaginatedController.refresh()` |
| Opening a page from the URL | `initialPage` |
| An API that only says if there is more | `PageResult.withoutTotal` |
| A table, cards or your own design | `NumberPaginated.custom` |
| Pages inside a `CustomScrollView` | `SliverNumberPaginated` |
| The paginator on top, at the bottom, or both | `PaginatorOptions.position` |
| A paginator that does not stretch on wide screens | `PaginatorOptions.maxWidth` |

## Choose a layout

| Layout | Constructor |
| --- | --- |
| Table, cards, `Wrap` or anything else | `NumberPaginated.custom` |
| `ListView` | `NumberPaginated.listView`, `listViewAsync` or `listViewPaged` |
| `GridView` | `NumberPaginated.gridView`, `gridViewAsync` or `gridViewPaged` |
| Slivers | `SliverNumberPaginated.list`, `.grid` or `.custom` |

The list and grid constructors depend on where the data is:

| Your data | Configuration | Equivalent `PageSource` |
| --- | --- | --- |
| Already in memory | `NumberPaginatedProps` | `PageSource.items` |
| An API that returns everything | `AsyncProperties` | `PageSource.all` |
| An API that returns one page | `PagedProperties` | `PageSource.pages` |

## Usage

### An API that returns one page at a time

`fetchPage` receives the page, starting at zero, and the page size. It returns the items of that page and how many items exist in total.

```dart
NumberPaginated<User>.listViewPaged(
  properties: PagedProperties(
    limit: 20,
    refreshKey: searchText, // Fetches again from the first page when it changes.
    fetchPage: (page, limit) async {
      final response = await api.users(
        page: page + 1, // If your API starts counting at one.
        perPage: limit,
        search: searchText,
      );
      return PageResult(items: response.users, totalItems: response.total);
    },
    itemBuilder: (context, index, user) => Text(user.name),
    onEmpty: () => const Center(child: Text('No users')),
    onError: (error, retry) => Center(
      child: TextButton(onPressed: retry, child: const Text('Try again')),
    ),
  ),
);
```

If the API does not tell how many items exist, say whether there are more. The page numbers appear as the user moves on:

```dart
fetchPage: (page, limit) async {
  final response = await api.users(page: page, perPage: limit);
  return PageResult.withoutTotal(
    items: response.users,
    hasMore: response.hasNext,
  );
},
```

### An API that returns everything

```dart
NumberPaginated<User>.listViewAsync(
  properties: AsyncProperties(
    fetchData: () => api.allUsers(), // Returns a Future<List<User>>.
    limit: 5,
    itemBuilder: (context, index, user) => Text(user.name),
    onError: (error) => Center(child: Text(error)),
  ),
);
```

`fetchData` runs again each time the parent widget rebuilds, except when the rebuild comes from `onPageChanged`. If you need control over when to fetch, use `PagedProperties`.

### Inside another scrollable widget

Set `shrinkWrap: true`. The outer widget does the scrolling, and all the items of the page are built at once:

```dart
SingleChildScrollView(
  child: Column(
    children: [
      const Header(),
      NumberPaginated<String>.listView(
        properties: NumberPaginatedProps(
          data: items,
          limit: 10,
          shrinkWrap: true,
          itemBuilder: (context, index, item) => Text(item),
        ),
      ),
    ],
  ),
);
```

For long pages, use a `CustomScrollView`, which only builds what is visible:

```dart
CustomScrollView(
  slivers: [
    const SliverAppBar(title: Text('Users')),
    SliverNumberPaginated<User>.list(
      source: PageSource.pages(fetchUsers),
      limit: 50,
      itemBuilder: (context, index, user) => Text(user.name),
    ),
  ],
);
```

### Your own controls

Hide the paginator and draw it wherever you want with the state that `custom` receives:

```dart
NumberPaginated<User>.custom(
  source: PageSource.pages(fetchUsers),
  limit: 12,
  paginatorOptions: const PaginatorOptions(position: PaginatorPosition.hidden),
  builder: (context, state) => Column(
    children: [
      Wrap(children: [for (final user in state.items) UserCard(user)]),
      TextButton(
        onPressed: state.page + 1 < state.totalPages
            ? () => state.goToPage(state.page + 1)
            : null,
        child: Text('Page ${state.page + 1} of ${state.totalPages}. Next'),
      ),
    ],
  ),
);
```

To keep the page numbers and change only the texts, use `rangeBuilder` and `pageSizeBuilder` in `PaginatorOptions`:

```dart
PaginatorOptions(
  rangeBuilder: (context, range) =>
      Text('${range.first} to ${range.last}, ${range.total} in total'),
);
```

## Properties

Common to every constructor:

| Property | Description |
| --- | --- |
| `limit` | Number of items per page. |
| `initialPage` | The page to show first, starting at zero. |
| `onPageChanged` | Called with the zero-based page when the first page is ready and on each change. |
| `paginatorController` | Moves between pages from your code. With `NumberPaginatedController` it can also refresh. Dispose it yourself. |
| `paginatorOptions` | Position, width, page sizes and range of items. |
| `paginatorBuilder` | Replaces the page numbers. |
| `onLoading` | Shown during the first load. Remote data only. |
| `onEmpty` | Shown when there are no items. |
| `onError` | Shown when fetching fails. Remote data only. |

For data fetched page by page:

| Property | Description |
| --- | --- |
| `refreshKey` | Fetches again from the first page when it changes. |
| `keepItemsWhileLoading` | Keeps the previous items, dimmed, until the new ones arrive. It is true by default. |
| `reloadingBuilder` | Replaces the dimming. |
| `cachedPages` | How many visited pages are remembered. It is zero by default. |
| `prefetchNextPage` | Fetches the next page in advance. It is false by default. |

For lists and grids: `itemBuilder`, `separatorBuilder` (lists), `gridDelegate` (grids), `padding`, `physics`, `scrollController`, `scrollDirection`, `shrinkWrap` and `reverse`.

## Examples

The [example app](https://github.com/RichardM20/number_paginated/tree/main/example) has one tab for each case:

| Tab | What it shows | Code |
| --- | --- | --- |
| Orders table | A table with search, page sizes, cache and refresh | [orders_page.dart](https://github.com/RichardM20/number_paginated/blob/main/example/lib/orders_page.dart) |
| List Local, Grid Local | Data in memory | [main.dart](https://github.com/RichardM20/number_paginated/blob/main/example/lib/main.dart) |
| List Network, Grid Network | An API that returns everything | [main.dart](https://github.com/RichardM20/number_paginated/blob/main/example/lib/main.dart) |
| List Paged | An API that returns one page at a time | [main.dart](https://github.com/RichardM20/number_paginated/blob/main/example/lib/main.dart) |

## Custom paginator

The default paginator comes from [number_paginator](https://pub.dev/packages/number_paginator), which this package also exports. Use `paginatorBuilder` to configure it or to build your own. It receives the current page, the number of pages, and a function that changes the page:

```dart
NumberPaginated<String>.listView(
  properties: NumberPaginatedProps(
    data: items,
    limit: 5,
    itemBuilder: (context, index, item) => Text(item),
    paginatorController: controller,
    paginatorBuilder: (context, page, totalPages, onPageChanged) {
      return NumberPaginator(
        numberPages: totalPages,
        initialPage: page,
        controller: controller,
        child: const SizedBox(
          height: 48,
          child: Row(
            children: [
              PrevButton(),
              Expanded(child: NumberContent()),
              NextButton(),
            ],
          ),
        ),
      );
    },
  ),
);
```

## Migrating from 1.0.x

Your code keeps compiling and working. You may see deprecation warnings for options that will be removed in 2.0.0:

| Deprecated | What to do |
| --- | --- |
| `AsyncProperties.totalCount` | It was used as a number of pages, not of items, and it added empty pages. Remove it, or fetch page by page as shown below. |
| `NumberPaginatedProps.onLoading` and `onError` | Remove them. They never had any effect, because local data does not load or fail. |

One more change in 2.0.0 cannot show a warning in the editor: the `item` that `itemBuilder` receives in `NumberPaginatedProps` and `AsyncProperties` will have the type of your data instead of `dynamic`. Most code will not notice. It only matters if your builder uses a member that the declared type does not have, for example with a `List<Object>`. To be ready, declare the real type: `NumberPaginated<User>.listView(...)` with a `List<User>`.

If your API returns one page at a time, change this:

```dart
NumberPaginated<User>.listViewAsync(
  properties: AsyncProperties(
    limit: 20,
    totalCount: 5,
    fetchData: () => api.allUsers(),
    itemBuilder: (context, index, user) => Text(user.name),
  ),
);
```

to this:

```dart
NumberPaginated<User>.listViewPaged(
  properties: PagedProperties(
    limit: 20,
    fetchPage: (page, limit) async {
      final response = await api.users(page: page, perPage: limit);
      return PageResult(items: response.users, totalItems: response.total);
    },
    itemBuilder: (context, index, user) => Text(user.name),
  ),
);
```

## Using material_ui

This package still uses `package:flutter/material.dart`, so that it keeps working on Flutter versions before 3.47. If your app has moved to [material_ui](https://pub.dev/packages/material_ui), wrap it with `MaterialUiCompatibilityBridge` to share your theme with this package.
