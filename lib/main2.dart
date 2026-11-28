import 'package:flutter/material.dart';

void main() {
  runApp(const ToguNavigatorApp());
}

// ============================================================
// APP
// ============================================================

class ToguNavigatorApp extends StatelessWidget {
  const ToguNavigatorApp({super.key});

  static const Color burgundy = Color(0xFF8B1E3F);
  static const Color background = Color(0xFFF7F7F9);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Навигатор ТОГУ',

      theme: ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(
          seedColor: burgundy,
          brightness: Brightness.light,
        ),

        scaffoldBackgroundColor: background,

        fontFamily: 'Roboto',
      ),

      home: const HomeScreen(),
    );
  }
}

// ============================================================
// HOME SCREEN
// ============================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  static const Color burgundy = Color(0xFF8B1E3F);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),

      body: SafeArea(
        bottom: false,

        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),

          slivers: [
            // ==================================================
            // HEADER + SEARCH
            // ==================================================

            const SliverToBoxAdapter(
              child: _HeaderWithSearch(),
            ),

            // ==================================================
            // QUICK ACTIONS
            // ==================================================

            const SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),

              sliver: SliverToBoxAdapter(
                child: _QuickActions(),
              ),
            ),

            // ==================================================
            // BUILDINGS TITLE
            // ==================================================

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),

              sliver: SliverToBoxAdapter(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,

                  children: [
                    const Expanded(
                      child: Text(
                        'Корпуса',

                        style: TextStyle(
                          fontSize: 24,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: burgundy,
                        ),
                      ),
                    ),

                    GestureDetector(
                      onTap: () {},

                      child: const Row(
                        children: [
                          Text(
                            'Все корпуса',

                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: burgundy,
                            ),
                          ),

                          SizedBox(width: 2),

                          Icon(
                            Icons.chevron_right,
                            color: burgundy,
                            size: 19,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ==================================================
            // BUILDINGS LIST
            // ==================================================

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),

              sliver: SliverList(
                delegate: SliverChildListDelegate(
                  const [
                    BuildingCard(
                      name: 'Главный корпус',
                      address: 'ул. Шевченко, 68',
                      description: 'Учебные корпуса, администрация',
                      icon: Icons.account_balance_outlined,
                    ),

                    SizedBox(height: 10),

                    BuildingCard(
                      name: 'Учебный корпус №2',
                      address: 'ул. Тихоокеанская, 136',
                      description: 'Факультеты, аудитории',
                      icon: Icons.school_outlined,
                    ),

                    SizedBox(height: 10),

                    BuildingCard(
                      name: 'Научная библиотека',
                      address: 'ул. Шевченко, 68',
                      description: 'Читальные залы, электронные ресурсы',
                      icon: Icons.menu_book_outlined,
                    ),

                    SizedBox(height: 10),

                    BuildingCard(
                      name: 'Спортивный комплекс',
                      address: 'ул. Тихоокеанская, 136',
                      description: 'Спортзалы, бассейн',
                      icon: Icons.sports_basketball_outlined,
                    ),

                    SizedBox(height: 10),

                    BuildingCard(
                      name: 'Общежитие №1',
                      address: 'ул. Серышева, 70',
                      description: 'Жилые комнаты',
                      icon: Icons.home_outlined,
                    ),

                    SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // ========================================================
      // BOTTOM NAVIGATION
      // ========================================================

      bottomNavigationBar: NavigationBar(
        height: 72,

        elevation: 0,

        backgroundColor: const Color(0xFFF9F7FA),

        selectedIndex: selectedIndex,

        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },

        indicatorColor: const Color(0xFFF0D7DF),

        labelBehavior:
            NavigationDestinationLabelBehavior.alwaysShow,

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Главная',
          ),

          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Карта',
          ),

          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Избранное',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HEADER + SEARCH
// ============================================================

class _HeaderWithSearch extends StatelessWidget {
  const _HeaderWithSearch();

  static const Color burgundy = Color(0xFF8B1E3F);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // Высота всего блока вместе с поиском.
      height: 260,

      child: Stack(
        clipBehavior: Clip.none,

        children: [
          // ==================================================
          // BURGUNDY HEADER
          // ==================================================

          Container(
            height: 210,

            decoration: const BoxDecoration(
              color: burgundy,

              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),

            child: Stack(
              clipBehavior: Clip.hardEdge,

              children: [
                // ============================================
                // DECORATIVE STAR
                // ============================================

                Positioned(
                  right: -22,
                  top: 3,

                  child: Opacity(
                    opacity: 0.13,

                    child: Icon(
                      Icons.star_outline,
                      size: 118,
                      color: Colors.white,
                    ),
                  ),
                ),

                // ============================================
                // DECORATIVE BUILDING
                // ============================================

                Positioned(
                  right: -16,
                  bottom: -22,

                  child: Opacity(
                    opacity: 0.10,

                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,

                      children: [
                        Container(
                          width: 22,
                          height: 64,
                          color: Colors.white,
                        ),

                        const SizedBox(width: 9),

                        Container(
                          width: 22,
                          height: 80,
                          color: Colors.white,
                        ),

                        const SizedBox(width: 9),

                        Container(
                          width: 22,
                          height: 92,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),

                // ============================================
                // HEADER CONTENT
                // ============================================

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    22,
                    14,
                    22,
                    0,
                  ),

                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      // ----------------------------------------
                      // LOGO
                      // ----------------------------------------

                      Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.center,

                        children: [
                          const _ToguLogo(),

                          const SizedBox(width: 9),

                          const Text(
                            'ТИХООКЕАНСКИЙ\n'
                            'ГОСУДАРСТВЕННЫЙ\n'
                            'УНИВЕРСИТЕТ',

                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              height: 1.08,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // ----------------------------------------
                      // TITLE
                      // ----------------------------------------

                      const Text(
                        'Навигатор',

                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          height: 1.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      // ----------------------------------------
                      // LOCATION
                      // ----------------------------------------

                      const Text(
                        'ТОГУ • Хабаровск',

                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          height: 1.0,
                          fontWeight: FontWeight.w400,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // ----------------------------------------
                      // DESCRIPTION
                      // ----------------------------------------

                      const Text(
                        'Твой путь по университету\n'
                        'начинается здесь',

                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ==================================================
          // SEARCH
          // ==================================================

          Positioned(
            left: 20,
            right: 20,
            top: 178,

            child: Material(
              elevation: 5,

              shadowColor: Colors.black26,

              borderRadius: BorderRadius.circular(18),

              child: TextField(
                textInputAction: TextInputAction.search,

                decoration: InputDecoration(
                  hintText:
                      'Найти аудиторию, корпус или место',

                  hintStyle: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                  ),

                  prefixIcon: const Icon(
                    Icons.search,
                    size: 24,
                    color: Color(0xFF687080),
                  ),

                  filled: true,

                  fillColor: Colors.white,

                  contentPadding:
                      const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 6,
                  ),

                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(18),

                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TOGU LOGO
// ============================================================

class _ToguLogo extends StatelessWidget {
  const _ToguLogo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 36,

      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,

            child: Container(
              width: 15,
              height: 9,
              color: Colors.white,
            ),
          ),

          Positioned(
            left: 19,
            top: 0,

            child: Container(
              width: 15,
              height: 9,
              color: Colors.white,
            ),
          ),

          Positioned(
            left: 6,
            top: 10,

            child: Container(
              width: 29,
              height: 9,
              color: Colors.white,
            ),
          ),

          Positioned(
            left: 12,
            top: 20,

            child: Container(
              width: 17,
              height: 12,
              color: Colors.white,
            ),
          ),

          Positioned(
            left: 0,
            top: 20,

            child: Container(
              width: 9,
              height: 9,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// QUICK ACTIONS
// ============================================================

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: QuickActionCard(
            icon: Icons.map_outlined,
            title: 'Карта',
            subtitle: 'План корпусов\nи этажей',
            onTap: () {},
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: QuickActionCard(
            icon: Icons.my_location,
            title: 'Где я?',
            subtitle: 'Определить своё\nместоположение',
            onTap: () {},
          ),
        ),
      ],
    );
  }
}

// ============================================================
// QUICK ACTION CARD
// ============================================================

class QuickActionCard extends StatelessWidget {
  const QuickActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  static const Color burgundy = Color(0xFF8B1E3F);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,

      elevation: 1,

      borderRadius: BorderRadius.circular(16),

      child: InkWell(
        onTap: onTap,

        borderRadius: BorderRadius.circular(16),

        child: SizedBox(
          height: 100,

          child: Padding(
            padding: const EdgeInsets.all(12),

            child: Row(
              children: [
                // ==========================================
                // ICON
                // ==========================================

                Container(
                  width: 44,
                  height: 44,

                  decoration: BoxDecoration(
                    color: const Color(0xFFF5E2E7),
                    borderRadius:
                        BorderRadius.circular(13),
                  ),

                  child: Icon(
                    icon,
                    color: burgundy,
                    size: 24,
                  ),
                ),

                const SizedBox(width: 10),

                // ==========================================
                // TEXT
                // ==========================================

                Expanded(
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        title,

                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        subtitle,

                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 11,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),

                // ==========================================
                // ARROW
                // ==========================================

                const Icon(
                  Icons.chevron_right,
                  color: burgundy,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// BUILDING CARD
// ============================================================

class BuildingCard extends StatelessWidget {
  const BuildingCard({
    super.key,
    required this.name,
    required this.address,
    required this.description,
    required this.icon,
  });

  final String name;
  final String address;
  final String description;
  final IconData icon;

  static const Color burgundy = Color(0xFF8B1E3F);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,

      elevation: 1,

      borderRadius: BorderRadius.circular(18),

      child: InkWell(
        onTap: () {},

        borderRadius: BorderRadius.circular(18),

        child: SizedBox(
          height: 106,

          child: Padding(
            padding: const EdgeInsets.all(10),

            child: Row(
              children: [
                // ==========================================
                // IMAGE / PLACEHOLDER
                // ==========================================

                Container(
                  width: 104,
                  height: 86,

                  decoration: BoxDecoration(
                    color: const Color(0xFFF1E7EA),

                    borderRadius:
                        BorderRadius.circular(13),
                  ),

                  child: Icon(
                    icon,
                    size: 36,
                    color: burgundy,
                  ),
                ),

                const SizedBox(width: 12),

                // ==========================================
                // INFORMATION
                // ==========================================

                Expanded(
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      // --------------------------------------
                      // NAME
                      // --------------------------------------

                      Text(
                        name,

                        maxLines: 1,

                        overflow:
                            TextOverflow.ellipsis,

                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 6),

                      // --------------------------------------
                      // ADDRESS
                      // --------------------------------------

                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: burgundy,
                          ),

                          const SizedBox(width: 4),

                          Expanded(
                            child: Text(
                              address,

                              maxLines: 1,

                              overflow:
                                  TextOverflow.ellipsis,

                              style: TextStyle(
                                color:
                                    Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 4),

                      // --------------------------------------
                      // DESCRIPTION
                      // --------------------------------------

                      Row(
                        children: [
                          const Icon(
                            Icons.account_balance_outlined,
                            size: 15,
                            color: burgundy,
                          ),

                          const SizedBox(width: 4),

                          Expanded(
                            child: Text(
                              description,

                              maxLines: 1,

                              overflow:
                                  TextOverflow.ellipsis,

                              style: TextStyle(
                                color:
                                    Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ==========================================
                // ARROW
                // ==========================================

                const Icon(
                  Icons.chevron_right,
                  size: 22,
                  color: burgundy,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}