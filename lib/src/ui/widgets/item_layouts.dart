// See page_content.dart for why this library is still used.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:number_paginated_list/src/core/types/def_types.dart';
import 'package:number_paginated_list/src/models/properties.dart';

/// Lays out the items of a page as a [ListView].
ListBuilder listLayout<I>(GeneralProperties<I> properties) =>
    (context, items) => ListView.separated(
      separatorBuilder:
          properties.separatorBuilder ?? (context, index) => const Divider(),
      padding: properties.padding,
      physics: properties.physics,
      controller: properties.scrollController,
      shrinkWrap: properties.shrinkWrap,
      scrollDirection: properties.scrollDirection,
      reverse: properties.reverse,
      itemCount: items.length,
      itemBuilder:
          (context, index) =>
              properties.itemBuilder(context, index, items[index] as I),
    );

/// Lays out the items of a page as a [GridView].
ListBuilder gridLayout<I>(GeneralProperties<I> properties) =>
    (context, items) => GridView.builder(
      gridDelegate: properties.gridDelegate,
      padding: properties.padding,
      physics: properties.physics,
      controller: properties.scrollController,
      shrinkWrap: properties.shrinkWrap,
      scrollDirection: properties.scrollDirection,
      reverse: properties.reverse,
      itemCount: items.length,
      itemBuilder:
          (context, index) =>
              properties.itemBuilder(context, index, items[index] as I),
    );
