// See page_content.dart for why this library is still used.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:number_paginated_list/src/models/properties.dart';
import 'package:number_paginated_list/src/ui/widgets/page_content.dart';

/// Lays out the items of a page as a [ListView].
PageLayout<T> listLayout<T extends I, I>(GeneralProperties<I> properties) =>
    (context, state, isNested) => ListView.separated(
      separatorBuilder:
          properties.separatorBuilder ?? (context, index) => const Divider(),
      padding: properties.padding,
      // Otherwise it would take the drags meant for the outer scrollable.
      physics:
          isNested ? const NeverScrollableScrollPhysics() : properties.physics,
      primary: isNested ? false : null,
      controller: properties.scrollController,
      shrinkWrap: properties.shrinkWrap,
      scrollDirection: properties.scrollDirection,
      reverse: properties.reverse,
      itemCount: state.items.length,
      itemBuilder:
          (context, index) =>
              properties.itemBuilder(context, index, state.items[index]),
    );

/// Lays out the items of a page as a [GridView].
PageLayout<T> gridLayout<T extends I, I>(GeneralProperties<I> properties) =>
    (context, state, isNested) => GridView.builder(
      gridDelegate: properties.gridDelegate,
      padding: properties.padding,
      // Otherwise it would take the drags meant for the outer scrollable.
      physics:
          isNested ? const NeverScrollableScrollPhysics() : properties.physics,
      primary: isNested ? false : null,
      controller: properties.scrollController,
      shrinkWrap: properties.shrinkWrap,
      scrollDirection: properties.scrollDirection,
      reverse: properties.reverse,
      itemCount: state.items.length,
      itemBuilder:
          (context, index) =>
              properties.itemBuilder(context, index, state.items[index]),
    );
