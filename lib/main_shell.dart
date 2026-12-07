import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import 'add_promotion_screen.dart';
import 'explore_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';

class MainShell extends StatefulWidget {
  final User firebaseUser;
  const MainShell({super.key, required this.firebaseUser});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _authService = AuthService();
  int _currentIndex = 0;
  String _exploreCategory = 'All';

  void _goToExploreWithCategory(String category) {
    setState(() {
      _exploreCategory = category;
      _currentIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _authService.streamUserProfile(widget.firebaseUser.uid),
      builder: (context, snapshot) {
        final appUser = snapshot.data;

        final screens = [
          HomeScreen(
            currentUserId: widget.firebaseUser.uid,
            onNavigateToAdd: () => setState(() => _currentIndex = 2),
            onSelectCategoryExplore: _goToExploreWithCategory,
          ),
          ExploreScreen(
            currentUserId: widget.firebaseUser.uid,
            initialCategory: _exploreCategory,
          ),
          AddPromotionScreen(
            firebaseUser: widget.firebaseUser,
            appUser: appUser,
            onSubmitted: () => setState(() => _currentIndex = 4),
          ),
          SavedScreen(
            currentUserId: widget.firebaseUser.uid,
            onExploreTap: () => setState(() => _currentIndex = 1),
          ),
          ProfileScreen(
            firebaseUser: widget.firebaseUser,
            appUser: appUser,
          ),
        ];

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: screens,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) {
              setState(() {
                if (idx == 1 && _currentIndex != 1) {
                  _exploreCategory = 'All';
                }
                _currentIndex = idx;
              });
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore_rounded),
                label: 'Explore',
              ),
              NavigationDestination(
                icon: Icon(Icons.add_circle_outline_rounded),
                selectedIcon: Icon(Icons.add_circle_rounded),
                label: 'Add',
              ),
              NavigationDestination(
                icon: Icon(Icons.bookmark_border_rounded),
                selectedIcon: Icon(Icons.bookmark_rounded),
                label: 'Saved',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}
