import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// En üstteki rotanın yolu (itilen `/proje/<id>` dahil).
String routerLocation(WidgetTester t) =>
    GoRouter.of(t.element(find.byType(Scaffold).first))
        .routerDelegate
        .currentConfiguration
        .matches
        .last
        .matchedLocation;
