## 2.0.0

Removes what was deprecated in 1.1.0. If your code shows no warnings on 1.2.0, it most likely needs no changes. See [Migrating from 1.x](https://github.com/RichardM20/number_paginated#migrating-from-1x).

**Breaking**

* Removed `AsyncProperties.totalCount`. Use `PagedProperties` if your API is paginated.
* Removed `onLoading` and `onError` from `NumberPaginatedProps`, where they had no effect.
* The `item` of `itemBuilder` has the type of your data in `NumberPaginatedProps` and `AsyncProperties`, instead of `dynamic`. The editor can now complete its members and find mistakes.

## 1.2.0

Everything is optional, and code written for earlier versions keeps working.

**New**

* `NumberPaginated.custom` hands over the items and the state, to draw a table, cards or any other layout.
* `SliverNumberPaginated` works inside a `CustomScrollView`.
* `cachedPages` remembers visited pages, and `prefetchNextPage` fetches the next one in advance.
* `NumberPaginatedController.refresh()` loads the items again without leaving the current page.
* `PaginatorOptions` adds a page size selector, the range of items on screen, and the position of the paginator: top, bottom, both or hidden.
* `PaginatorOptions.maxWidth` keeps the paginator centered on wide screens.
* `initialPage` opens any page first, for example from a URL.
* `PageResult.withoutTotal` supports APIs that only tell if there are more items.
* Lists and grids with `shrinkWrap: true` work inside a `SingleChildScrollView`.

**Changed**

* Lists and grids fetched page by page keep the previous items on screen, dimmed, while others load. Use `keepItemsWhileLoading: false` to show `onLoading` instead, or `reloadingBuilder` to change the look.
* `PageResult.totalItems` can be null, when it was created with `PageResult.withoutTotal`.

**Fixed**

* With large text sizes, page numbers are no longer cut. Page 1235 could read as page 12.

**Coming in 2.0.0**

* `AsyncProperties.totalCount`, and `onLoading` and `onError` in `NumberPaginatedProps`, will be removed. They are deprecated since 1.1.0.
* The `item` of `itemBuilder` will have the type of your data in `NumberPaginatedProps` and `AsyncProperties`, where it is `dynamic` today.

## 1.1.0

Code written for 1.0.x keeps compiling. See [Migrating from 1.0.x](https://github.com/RichardM20/number_paginated#migrating-from-10x).

**New**

* `NumberPaginated.listViewPaged` and `NumberPaginated.gridViewPaged` ask your API for one page at a time. They come with `refreshKey` to fetch again, and `onError` receives the original error and a `retry` function.
* `onEmpty` builds a widget for when there are no items.

**Deprecated, to be removed in 2.0.0**

* `AsyncProperties.totalCount`. It was used as a number of pages, not of items. Use `PagedProperties` if your API is paginated.
* `onLoading` and `onError` in `NumberPaginatedProps`. They never had any effect.

**Fixed**

* Calling `setState` inside `onPageChanged` no longer reloads the data endlessly or goes back to the first page.
* Local lists keep the current page when the parent rebuilds with the same items.
* Empty lists no longer throw an error.
* `onPageChanged` is called once per page change instead of twice.
* A slow response no longer replaces a more recent one.
* The controller can be replaced, and moving it before the first page or after the last one no longer throws an error.
* Changing the page scrolls back to the top, and stateful items no longer inherit the state of the previous page.
* Local lists show their items on the first frame, without a loading indicator.

## 1.0.2

* Demo web added
* Readme updated
* Example adjusted to web

## 1.0.1

* topics added
* repository added
* readme fixed

## 1.0.0

* The package is published with the initial stable release.
