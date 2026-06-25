import 'package:flutter/material.dart';

/// Dùng ở grid_message, row_message, map_widget
IconData categoryIcon(String category) {
  final c = category.toLowerCase();
  if (c.contains('restaurant') || c.contains('food') || c.contains('dining'))
    return Icons.restaurant;
  if (c.contains('cafe') || c.contains('coffee') || c.contains('bakery'))
    return Icons.local_cafe;
  if (c.contains('bar') || c.contains('pub')) return Icons.local_bar;
  if (c.contains('hotel') || c.contains('lodging') || c.contains('resort'))
    return Icons.hotel;
  if (c.contains('museum') || c.contains('gallery')) return Icons.museum;
  if (c.contains('park') || c.contains('garden'))    return Icons.park;
  if (c.contains('beach'))                           return Icons.beach_access;
  if (c.contains('temple') || c.contains('pagoda'))  return Icons.temple_buddhist;
  if (c.contains('shopping') || c.contains('mall') || c.contains('market'))
    return Icons.shopping_bag;
  if (c.contains('attraction') || c.contains('landmark'))
    return Icons.photo_camera;
  if (c.contains('spa') || c.contains('wellness')) return Icons.spa;
  return Icons.place;
}

/// Dùng trong map markers
String categoryEmoji(String category) {
  final c = category.toLowerCase();
  if (c.contains('restaurant') || c.contains('food') || c.contains('dining') ||
      c.contains('vietnamese')) return '🍽';
  if (c.contains('cafe') || c.contains('coffee')) return '☕';
  if (c.contains('bar') || c.contains('drink'))   return '🍸';
  if (c.contains('hotel') || c.contains('lodging') || c.contains('resort') ||
      c.contains('stay')) return '🏨';
  if (c.contains('museum') || c.contains('gallery')) return '🏛';
  if (c.contains('park') || c.contains('garden'))    return '🌿';
  if (c.contains('beach'))                            return '🏖';
  if (c.contains('temple') || c.contains('pagoda'))  return '⛩';
  if (c.contains('shop') || c.contains('mall') || c.contains('market'))
    return '🛍';
  return '📍';
}