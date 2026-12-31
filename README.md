# NumberPaginatedList

[![pub package](https://img.shields.io/pub/v/number_paginated_list.svg)](https://pub.dev/packages/number_paginated_list)
[![analysis](https://github.com/RichardM20/number_paginated/workflows/analysis/badge.svg)](https://github.com/RichardM20/number_paginated/actions)
[![demo](https://img.shields.io/badge/web-online-blue)](https://richardm20.github.io/number_paginated/)

A highly configurable numeric pagination widget for Flutter, perfect for managing large datasets from local lists or remote APIs. It provides a complete solution with support for ListView and GridView, including loading and error states, as well as fully customizable pagination controls.

This widget was developed in conjunction with the [number_paginator](https://github.com/WieFel/number_paginator) package, and therefore has a direct dependency on it to deliver an efficient and seamless pagination experience.

## Preview

<p align="center">
  <img src="https://github.com/RichardM20/number_paginated/raw/main/screenshots/demo.gif" width="220" />
  <img src="https://github.com/RichardM20/number_paginated/raw/main/screenshots/paginated_list_view.png" width="220" />
  <img src="https://github.com/RichardM20/number_paginated/raw/main/screenshots/paginated_list_grid.png" width="220" />
</p>

## Features

- **Local data**: paginate a list that is already in memory.
- **Remote data**: fetch everything at once, or ask your API for one page at a time.
- **Lists and grids**: every kind of data works with `ListView` and `GridView`.
- **States**: loading, empty and error, with retry.
- **Customizable**: separators, grid layout and the paginator itself.

## Which one do I need?

| Your data | List | Grid | Configuration |
| --- | --- | --- | --- |
| Already in memory | `NumberPaginated.listView` | `NumberPaginated.gridView` | `NumberPaginatedProps` |
| An API that returns everything | `NumberPaginated.listViewAsync` | `NumberPaginated.gridViewAsync` | `AsyncProperties` |
| An API that returns one page | `NumberPaginated.listViewPaged` | `NumberPaginated.gridViewPaged` | `PagedProperties` |

## Usage

### Local data

```dart
NumberPaginated<String>.listView(
  properties: NumberPaginatedProps(
    data: List.generate(100, (i) => 'item $i'),
    limit: 5,
    itemBuilder: (context, index, item) => Text(item),
  ),
);
```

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

## Properties

| Property | Description |
| --- | --- |
| `limit` | Number of items per page. |
| `itemBuilder` | Builds each item. `index` is its position within the page. |
| `onPageChanged` | Called with the zero-based page when the first page is ready and on each change. |
| `paginatorController` | Moves between pages from your code. Dispose it yourself. |
| `paginatorBuilder` | Replaces the default paginator. |
| `onLoading` | Shown while loading. Remote data only. |
| `onEmpty` | Shown when there are no items. |
| `onError` | Shown when fetching fails. Remote data only. |
| `separatorBuilder` | Separators between items. Lists only. |
| `gridDelegate` | Layout of the grid. Grids only. |
| `padding`, `physics`, `scrollController`, `scrollDirection`, `shrinkWrap`, `reverse` | Passed to the list or grid. |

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

Your code keeps compiling and working on 1.1.0. You may see deprecation warnings for options that will be removed in 2.0.0:

| Deprecated | What to do |
| --- | --- |
| `AsyncProperties.totalCount` | It was used as a number of pages, not of items, and it added empty pages. Remove it, or fetch page by page as shown below. |
| `NumberPaginatedProps.onLoading` and `onError` | Remove them. They never had any effect, because local data does not load or fail. |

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
