import 'package:flutter/foundation.dart';

// ============================================================
// 👁 NAV VISIBILITY — whether the floating bottom bar is shown
// ============================================================
/// Set by RootShell (hides on scroll down / after a while idle, shows on
/// scroll up). Floating buttons read it to stay above the bar.
final navBarVisible = ValueNotifier<bool>(true);

/// Height the bar takes over the content when visible (bar + margin).
const navBarOverlap = 90.0;
