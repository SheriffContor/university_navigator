import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle, SystemUiOverlayStyle;
import 'package:flutter_svg/flutter_svg.dart';

void main() {
  runApp(const ToguNavigatorApp());
}

// ============================================================
// ЦВЕТА
// ============================================================

const Color kBurgundy = Color(0xFF8B1E3F);
const Color kBurgundyDark = Color(0xFF7A1935); // зона строки состояния
const Color kBackground = Color(0xFFF7F7F9);
const Color kIconBg = Color(0xFFF5E2E7);
const Color kImageBg = Color(0xFFF1E7EA);

/// Цвета подсветки помещений на схеме этажа (в формате SVG).
const String kHighlightTarget = '#8B1E3F'; // куда идти
const String kHighlightStart = '#2E7D32'; // где вы сейчас

// ============================================================
// МОДЕЛИ ДАННЫХ
// ============================================================

class Building {
  final String id;
  final String name;
  final String address;
  final String type;
  final String hours;
  final String note;
  final String image;

  const Building({
    required this.id,
    required this.name,
    required this.address,
    required this.type,
    required this.hours,
    required this.note,
    required this.image,
  });

  factory Building.fromJson(Map<String, dynamic> j) => Building(
        id: j['id'] as String,
        name: j['name'] as String,
        address: (j['address'] ?? '') as String,
        type: (j['type'] ?? '') as String,
        hours: (j['hours'] ?? '') as String,
        note: (j['note'] ?? '') as String,
        image: (j['image'] ?? '') as String,
      );
}

class Room {
  final String id;
  final String buildingId;
  final int floor;
  final String number;
  final String name;
  final String type;
  final String howToFind;
  final String plan;
  final String description;
  final String hours;

  const Room({
    required this.id,
    required this.buildingId,
    required this.floor,
    required this.number,
    required this.name,
    required this.type,
    required this.howToFind,
    required this.plan,
    required this.description,
    required this.hours,
  });

  factory Room.fromJson(Map<String, dynamic> j) => Room(
        id: j['id'] as String,
        buildingId: j['buildingId'] as String,
        floor: (j['floor'] as num).toInt(),
        number: (j['number'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        type: (j['type'] ?? '') as String,
        howToFind: (j['howToFind'] ?? '') as String,
        plan: (j['plan'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        hours: (j['hours'] ?? '') as String,
      );

  /// Заголовок для списков: «245ц · Профком» (или только название, если номера нет).
  String get title => number.isEmpty ? name : '$number · $name';
}

// ============================================================
// ЗАГРУЗКА ДАННЫХ
// ============================================================

/// Файлы с помещениями: можно вести по одному на этаж или корпус.
/// Новый файл положите в assets/data и добавьте его сюда.
const List<String> kRoomFiles = [
  'assets/data/rooms.json',
  'assets/data/rooms_k1_floor5.json',
];

/// «Стоимость» подъёма на один этаж, в тех же единицах, что и длина пути на схеме.
/// Чем больше число, тем охотнее маршрут обходит лишние подъёмы.
const double kStairsFloorCost = 150.0;

/// Названия лестниц для текстовых подсказок (в родительном падеже).
/// Метка лестницы задаётся в поле "stairs" графа этажа.
const Map<String, String> kStairsNames = {
  'center_left': 'левой центральной лестницы',
  'center_right': 'правой центральной лестницы',
  'right_top_1': 'правой верхней лестницы 1',
  'right_top_2': 'правой верхней лестницы 2',
  'right_bottom_1': 'правой нижней лестницы 1',
  'right_bottom_2': 'правой нижней лестницы 2',
  'left_top_1': 'левой верхней лестницы 1',
  'left_top_2': 'левой верхней лестницы 2',
  'left_bottom_1': 'левой нижней лестницы 1',
  'left_bottom_2': 'левой нижней лестницы 2',
};

/// Графы проходов (по одному на этаж). По ним строится маршрут.
/// Если графа для этажа нет, маршрут показывается текстом.
const List<String> kGraphFiles = [
  'assets/data/graph_k1_floor5.json',
];

// ---------------------------------------------------------------------------
// Граф проходов и маршрут
// ---------------------------------------------------------------------------

class GraphNode {
  final String key; // корпус|этаж|id — уникален во всём приложении
  final String buildingId;
  final int floor;
  final double x;
  final double y;
  final String stairs; // метка лестницы ('left', 'right'...) или пусто

  const GraphNode({
    required this.key,
    required this.buildingId,
    required this.floor,
    required this.x,
    required this.y,
    required this.stairs,
  });

  Offset get point => Offset(x, y);
}

class FloorGraph {
  final String buildingId;
  final int floor;
  final String plan;
  final List<GraphNode> nodes;
  final List<List<String>> edges;
  final Map<String, String> rooms; // id помещения -> id узла внутри этого файла
  final double scale; // множитель длины, если схемы этажей нарисованы в разном масштабе

  const FloorGraph({
    required this.buildingId,
    required this.floor,
    required this.plan,
    required this.nodes,
    required this.edges,
    required this.rooms,
    this.scale = 1.0,
  });

  String keyOf(String nodeId) => '$buildingId|$floor|$nodeId';

  factory FloorGraph.fromJson(Map<String, dynamic> j) {
    final b = j['building'] as String;
    final f = (j['floor'] as num).toInt();
    return FloorGraph(
      buildingId: b,
      floor: f,
      plan: (j['plan'] ?? '') as String,
      nodes: (j['nodes'] as List<dynamic>).map((e) {
        final n = e as Map<String, dynamic>;
        return GraphNode(
          key: '$b|$f|${n['id']}',
          buildingId: b,
          floor: f,
          x: (n['x'] as num).toDouble(),
          y: (n['y'] as num).toDouble(),
          stairs: (n['stairs'] ?? '') as String,
        );
      }).toList(),
      edges: (j['edges'] as List<dynamic>)
          .map((e) => (e as List<dynamic>).map((x) => x as String).toList())
          .toList(),
      rooms: (j['rooms'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, v as String)),
      scale: (j['scale'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

class _Edge {
  final String to;
  final double cost;

  const _Edge(this.to, this.cost);
}

/// Часть маршрута на одном этаже.
class RouteSegment {
  final String buildingId;
  final int floor;
  final List<Offset> points;
  final String leavesVia; // метка лестницы, по которой уходим с этажа ('' — конец)

  const RouteSegment({
    required this.buildingId,
    required this.floor,
    required this.points,
    required this.leavesVia,
  });
}

/// Что нарисовать поверх схемы: линия маршрута, старт, финиш, лестницы.
class PlanOverlay {
  final List<List<Offset>> lines;
  final Offset? start;
  final Offset? end;
  final List<Offset> stairs;

  const PlanOverlay({
    this.lines = const [],
    this.start,
    this.end,
    this.stairs = const [],
  });

  bool get isEmpty => lines.isEmpty;

  static String _n(double v) => v.toStringAsFixed(1);

  /// Фрагмент SVG, который добавляется в конец схемы.
  String toSvg() {
    final b = StringBuffer();
    for (final line in lines) {
      if (line.length < 2) continue;
      final d = StringBuffer('M ${_n(line.first.dx)} ${_n(line.first.dy)}');
      for (final p in line.skip(1)) {
        d.write(' L ${_n(p.dx)} ${_n(p.dy)}');
      }
      b.write('<path d="$d" fill="none" stroke="#1565C0" stroke-width="7" '
          'stroke-linecap="round" stroke-linejoin="round" stroke-opacity="0.9"/>');
    }
    for (final p in stairs) {
      b.write('<circle cx="${_n(p.dx)}" cy="${_n(p.dy)}" r="10" fill="#F57C00" '
          'stroke="#FFFFFF" stroke-width="3"/>');
    }
    final s = start;
    if (s != null) {
      b.write('<circle cx="${_n(s.dx)}" cy="${_n(s.dy)}" r="11" fill="#2E7D32" '
          'stroke="#FFFFFF" stroke-width="3"/>');
    }
    final e = end;
    if (e != null) {
      b.write('<circle cx="${_n(e.dx)}" cy="${_n(e.dy)}" r="11" '
          'fill="$kHighlightTarget" stroke="#FFFFFF" stroke-width="3"/>');
    }
    return b.toString();
  }
}

class RoutePath {
  final List<RouteSegment> segments;

  const RoutePath(this.segments);

  String get buildingId => segments.first.buildingId;

  /// Этажи по порядку прохождения маршрута.
  List<int> get floors {
    final out = <int>[];
    for (final s in segments) {
      if (!out.contains(s.floor)) out.add(s.floor);
    }
    return out;
  }

  PlanOverlay overlayFor(int floor) {
    final lines = <List<Offset>>[];
    final stairs = <Offset>[];
    Offset? start;
    Offset? end;
    for (var i = 0; i < segments.length; i++) {
      final s = segments[i];
      if (s.floor != floor || s.points.isEmpty) continue;
      lines.add(s.points);
      if (i == 0) {
        start = s.points.first;
      } else {
        stairs.add(s.points.first);
      }
      if (i == segments.length - 1) {
        end = s.points.last;
      } else {
        stairs.add(s.points.last);
      }
    }
    return PlanOverlay(lines: lines, start: start, end: end, stairs: stairs);
  }
}

// ---------------------------------------------------------------------------
// Данные приложения
// ---------------------------------------------------------------------------

class DataRepository {
  final List<Building> buildings;
  final List<Room> rooms;
  final List<FloorGraph> graphs;

  final Map<String, GraphNode> _nodes = {};
  final Map<String, List<_Edge>> _adj = {};
  final Map<String, String> _roomNode = {};

  DataRepository(this.buildings, this.rooms, [this.graphs = const []]) {
    _buildGraph();
  }

  static Future<DataRepository> load() async {
    final b = jsonDecode(await rootBundle.loadString('assets/data/buildings.json'))
        as List<dynamic>;

    final rooms = <Room>[];
    for (final path in kRoomFiles) {
      final list = jsonDecode(await rootBundle.loadString(path)) as List<dynamic>;
      rooms.addAll(
        list.map((e) => Room.fromJson(e as Map<String, dynamic>)),
      );
    }

    final graphs = <FloorGraph>[];
    for (final path in kGraphFiles) {
      try {
        final j =
            jsonDecode(await rootBundle.loadString(path)) as Map<String, dynamic>;
        graphs.add(FloorGraph.fromJson(j));
      } catch (_) {
        // Граф необязателен: без него маршрут показывается текстом.
      }
    }

    return DataRepository(
      b.map((e) => Building.fromJson(e as Map<String, dynamic>)).toList(),
      rooms,
      graphs,
    );
  }

  void _link(String a, String b, double cost) {
    (_adj[a] ??= []).add(_Edge(b, cost));
    (_adj[b] ??= []).add(_Edge(a, cost));
  }

  void _buildGraph() {
    for (final g in graphs) {
      for (final n in g.nodes) {
        _nodes[n.key] = n;
      }
      for (final e in g.edges) {
        final a = _nodes[g.keyOf(e[0])];
        final b = _nodes[g.keyOf(e[1])];
        if (a == null || b == null) continue;
        _link(a.key, b.key, (a.point - b.point).distance * g.scale);
      }
      g.rooms.forEach((roomId, nodeId) => _roomNode[roomId] = g.keyOf(nodeId));
    }

    // Одноимённые лестницы соседних этажей соединяем между собой.
    final byTag = <String, List<GraphNode>>{};
    for (final n in _nodes.values) {
      if (n.stairs.isEmpty) continue;
      (byTag['${n.buildingId}|${n.stairs}'] ??= []).add(n);
    }
    for (final list in byTag.values) {
      list.sort((a, b) => a.floor.compareTo(b.floor));
      for (var i = 0; i + 1 < list.length; i++) {
        final diff = (list[i + 1].floor - list[i].floor).abs();
        _link(list[i].key, list[i + 1].key, kStairsFloorCost * diff);
      }
    }
  }

  /// Кратчайший путь между двумя помещениями или null, если графа нет.
  RoutePath? findRoute(String fromRoomId, String toRoomId) {
    final start = _roomNode[fromRoomId];
    final goal = _roomNode[toRoomId];
    if (start == null || goal == null) return null;

    final dist = <String, double>{start: 0};
    final prev = <String, String>{};
    final done = <String>{};

    while (true) {
      String? u;
      var best = double.infinity;
      for (final en in dist.entries) {
        if (!done.contains(en.key) && en.value < best) {
          u = en.key;
          best = en.value;
        }
      }
      if (u == null) return null;
      if (u == goal) break;
      done.add(u);
      for (final e in _adj[u] ?? const <_Edge>[]) {
        final nd = best + e.cost;
        if (nd < (dist[e.to] ?? double.infinity)) {
          dist[e.to] = nd;
          prev[e.to] = u;
        }
      }
    }

    final keys = <String>[goal];
    while (keys.last != start) {
      keys.add(prev[keys.last]!);
    }
    final ordered = keys.reversed.map((k) => _nodes[k]!).toList();

    final segments = <RouteSegment>[];
    var points = <Offset>[];
    for (var i = 0; i < ordered.length; i++) {
      final n = ordered[i];
      if (i > 0) {
        final p = ordered[i - 1];
        if (n.floor != p.floor || n.buildingId != p.buildingId) {
          segments.add(RouteSegment(
            buildingId: p.buildingId,
            floor: p.floor,
            points: points,
            leavesVia: p.stairs,
          ));
          points = <Offset>[];
        }
      }
      points.add(n.point);
    }
    segments.add(RouteSegment(
      buildingId: ordered.last.buildingId,
      floor: ordered.last.floor,
      points: points,
      leavesVia: '',
    ));
    return RoutePath(segments);
  }

  Building? buildingById(String id) {
    for (final b in buildings) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// Файл схемы для этажа корпуса (у помещения этого этажа или в графе).
  String? planFor(String buildingId, int floor) {
    for (final r in rooms) {
      if (r.buildingId == buildingId && r.floor == floor && r.plan.isNotEmpty) {
        return r.plan;
      }
    }
    for (final g in graphs) {
      if (g.buildingId == buildingId && g.floor == floor && g.plan.isNotEmpty) {
        return g.plan;
      }
    }
    return null;
  }

  /// Схема для конкретного помещения: своя или общая для его этажа.
  String planForRoom(Room r) =>
      r.plan.isNotEmpty ? r.plan : (planFor(r.buildingId, r.floor) ?? '');

  /// Этажи корпуса, для которых есть схема (по убыванию).
  List<int> floorsWithPlan(String buildingId) {
    final floors = <int>{};
    for (final r in rooms) {
      if (r.buildingId == buildingId && r.plan.isNotEmpty) floors.add(r.floor);
    }
    for (final g in graphs) {
      if (g.buildingId == buildingId && g.plan.isNotEmpty) floors.add(g.floor);
    }
    return floors.toList()..sort((a, b) => b.compareTo(a));
  }

  List<Room> roomsOfBuilding(String buildingId) {
    final list = rooms.where((r) => r.buildingId == buildingId).toList();
    list.sort((a, b) {
      final byFloor = a.floor.compareTo(b.floor);
      return byFloor != 0 ? byFloor : a.number.compareTo(b.number);
    });
    return list;
  }
}

/// Приводит текст к виду для поиска: без регистра, пробелов, дефисов и «ё».
String normalize(String s) => s
    .toLowerCase()
    .replaceAll('ё', 'е')
    .replaceAll(RegExp(r'[\s\-_.,]'), '');

/// Иконка корпуса по его типу или названию.
IconData iconForBuilding(Building b) {
  final t = normalize('${b.type} ${b.name}');
  if (t.contains('библиотек')) return Icons.menu_book_outlined;
  if (t.contains('спорт')) return Icons.sports_basketball_outlined;
  if (t.contains('общежит')) return Icons.home_outlined;
  if (t.contains('администр')) return Icons.account_balance_outlined;
  if (t.contains('учебн')) return Icons.school_outlined;
  return Icons.apartment;
}

// ============================================================
// ПРИЛОЖЕНИЕ
// ============================================================

class ToguNavigatorApp extends StatelessWidget {
  const ToguNavigatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Навигатор ТОГУ',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kBurgundy,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: kBackground,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: kBurgundy,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

// ============================================================
// ГЛАВНЫЙ ЭКРАН
// ============================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Future<DataRepository> _future = DataRepository.load();
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  int selectedIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openBuilding(DataRepository repo, Building b) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BuildingScreen(repo: repo, building: b)),
    );
  }

  void _openRoom(DataRepository repo, Room r) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomScreen(
          repo: repo,
          room: r,
          building: repo.buildingById(r.buildingId),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        // На главной шапка бордовая — значки строки состояния делаем светлыми.
        value: (selectedIndex == 0
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent),
        child: selectedIndex == 0
            ? _buildHome()
            : SafeArea(
                bottom: false,
                child: _ComingSoon(
                  label: const ['Главная', 'Карта', 'Избранное', 'Профиль']
                      [selectedIndex],
                ),
              ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 72,
        elevation: 0,
        backgroundColor: const Color(0xFFF9F7FA),
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => setState(() => selectedIndex = index),
        indicatorColor: const Color(0xFFF0D7DF),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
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

  Widget _buildHome() {
    return FutureBuilder<DataRepository>(
      future: _future,
      builder: (context, snap) {
        final slivers = <Widget>[
          SliverToBoxAdapter(
            child: _HeaderWithSearch(
              controller: _controller,
              hasText: _query.isNotEmpty,
              onChanged: (v) => setState(() => _query = v),
              onClear: () {
                _controller.clear();
                setState(() => _query = '');
              },
            ),
          ),
        ];

        if (snap.connectionState != ConnectionState.done) {
          slivers.add(const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          ));
        } else if (snap.hasError) {
          slivers.add(SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Не удалось загрузить данные:\n${snap.error}'),
              ),
            ),
          ));
        } else {
          final repo = snap.data!;
          if (_query.trim().isEmpty) {
            slivers.addAll(_homeSlivers(repo));
          } else {
            slivers.addAll(_resultSlivers(repo));
          }
        }

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: slivers,
        );
      },
    );
  }

  // ---- Главная: быстрые действия и корпуса ----

  List<Widget> _homeSlivers(DataRepository repo) {
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        sliver: SliverToBoxAdapter(
          child: _QuickActions(
            onRoute: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => RouteScreen(repo: repo)),
            ),
            onWhereAmI: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                    'Определение местоположения по QR-коду и GPS появится позже'),
              ),
            ),
          ),
        ),
      ),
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
                    color: kBurgundy,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AllBuildingsScreen(repo: repo),
                  ),
                ),
                child: const Row(
                  children: [
                    Text(
                      'Все корпуса',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kBurgundy,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right, color: kBurgundy, size: 19),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, i) {
              final b = repo.buildings[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BuildingCard(
                  name: b.name,
                  address: b.address,
                  description: b.type,
                  icon: iconForBuilding(b),
                  image: b.image,
                  onTap: () => _openBuilding(repo, b),
                ),
              );
            },
            childCount: repo.buildings.length,
          ),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 20)),
    ];
  }

  // ---- Результаты поиска ----

  List<Widget> _resultSlivers(DataRepository repo) {
    final q = normalize(_query);

    final foundBuildings = repo.buildings
        .where((b) => normalize('${b.name} ${b.address}').contains(q))
        .toList();
    final foundRooms = repo.rooms
        .where((r) => normalize('${r.number} ${r.name} ${r.type}').contains(q))
        .toList();

    if (foundBuildings.isEmpty && foundRooms.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: Text('Ничего не найдено')),
        ),
      ];
    }

    final items = <Widget>[
      for (final b in foundBuildings)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: BuildingCard(
            name: b.name,
            address: b.address,
            description: b.type,
            icon: iconForBuilding(b),
                  image: b.image,
            onTap: () => _openBuilding(repo, b),
          ),
        ),
      for (final r in foundRooms)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: RoomResultCard(
            room: r,
            buildingName: repo.buildingById(r.buildingId)?.name ?? '',
            onTap: () => _openRoom(repo, r),
          ),
        ),
    ];

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        sliver: SliverList(delegate: SliverChildListDelegate(items)),
      ),
    ];
  }
}

// ============================================================
// ЗАГЛУШКА ДЛЯ НЕГОТОВЫХ РАЗДЕЛОВ
// ============================================================

class _ComingSoon extends StatelessWidget {
  final String label;

  const _ComingSoon({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.construction_outlined, size: 48, color: kBurgundy),
          const SizedBox(height: 12),
          Text(label,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Раздел появится позже',
              style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

// ============================================================
// ШАПКА С ПОИСКОМ
// ============================================================

class _HeaderWithSearch extends StatelessWidget {
  final TextEditingController controller;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _HeaderWithSearch({
    required this.controller,
    required this.hasText,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    // Высота строки состояния (часы, батарея): шапка рисуется и под ней.
    final top = MediaQuery.of(context).padding.top;

    return SizedBox(
      // Высота всего блока вместе с поиском.
      height: 260 + top,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ---- Бордовая шапка ----
          Container(
            height: 210 + top,
            decoration: const BoxDecoration(
              color: kBurgundy,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                // Зона строки состояния: однотонная, чуть темнее шапки
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: top,
                  child: const ColoredBox(color: kBurgundyDark),
                ),
                // Декоративная звезда
                Positioned(
                  right: -22,
                  top: 3 + top,
                  child: const Opacity(
                    opacity: 0.13,
                    child: Icon(Icons.star_outline,
                        size: 118, color: Colors.white),
                  ),
                ),
                // Декоративные «здания»
                Positioned(
                  right: -16,
                  bottom: -22,
                  child: Opacity(
                    opacity: 0.10,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(width: 22, height: 64, color: Colors.white),
                        const SizedBox(width: 9),
                        Container(width: 22, height: 80, color: Colors.white),
                        const SizedBox(width: 9),
                        Container(width: 22, height: 92, color: Colors.white),
                      ],
                    ),
                  ),
                ),
                // Содержимое шапки
                Padding(
                  padding: EdgeInsets.fromLTRB(22, 14 + top, 22, 0),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _ToguLogo(),
                          SizedBox(width: 9),
                          Text(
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
                      SizedBox(height: 14),
                      Text(
                        'Навигатор',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          height: 1.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'ТОГУ • Хабаровск',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          height: 1.0,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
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

          // ---- Поиск ----
          Positioned(
            left: 20,
            right: 20,
            top: 178 + top,
            child: Material(
              elevation: 5,
              shadowColor: Colors.black26,
              borderRadius: BorderRadius.circular(18),
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Найти аудиторию, корпус или место',
                  hintStyle: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 24,
                    color: Color(0xFF687080),
                  ),
                  suffixIcon: hasText
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: onClear,
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 6,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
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
// ЛОГОТИП ТОГУ
// ============================================================

class _ToguLogo extends StatelessWidget {
  const _ToguLogo();

  @override
  Widget build(BuildContext context) {
    Widget block(double l, double t, double w, double h) => Positioned(
          left: l,
          top: t,
          child: Container(width: w, height: h, color: Colors.white),
        );

    return SizedBox(
      width: 42,
      height: 36,
      child: Stack(
        children: [
          block(0, 0, 15, 9),
          block(19, 0, 15, 9),
          block(6, 10, 29, 9),
          block(12, 20, 17, 12),
          block(0, 20, 9, 9),
        ],
      ),
    );
  }
}

// ============================================================
// БЫСТРЫЕ ДЕЙСТВИЯ
// ============================================================

class _QuickActions extends StatelessWidget {
  final VoidCallback onRoute;
  final VoidCallback onWhereAmI;

  const _QuickActions({required this.onRoute, required this.onWhereAmI});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: QuickActionCard(
            icon: Icons.route,
            title: 'Маршрут',
            subtitle: 'Откуда и куда\nнужно пройти',
            onTap: onRoute,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: QuickActionCard(
            icon: Icons.my_location,
            title: 'Где я?',
            subtitle: 'Определить своё\nместоположение',
            onTap: onWhereAmI,
          ),
        ),
      ],
    );
  }
}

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
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: kIconBg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: kBurgundy, size: 24),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                const Icon(Icons.chevron_right, color: kBurgundy, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// КАРТОЧКА КОРПУСА
// ============================================================

class BuildingCard extends StatelessWidget {
  const BuildingCard({
    super.key,
    required this.name,
    required this.address,
    required this.description,
    required this.icon,
    required this.onTap,
    this.image = '',
  });

  final String name;
  final String address;
  final String description;
  final IconData icon;
  final VoidCallback onTap;
  final String image;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 106,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                // Фото корпуса (или иконка, если фото нет)
                BuildingImage(
                  image: image,
                  icon: icon,
                  width: 104,
                  height: 86,
                  radius: 13,
                  iconSize: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 15, color: kBurgundy),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.account_balance_outlined,
                              size: 15, color: kBurgundy),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 22, color: kBurgundy),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ИЗОБРАЖЕНИЕ КОРПУСА
// ============================================================

/// Показывает фото из assets/images/buildings/<image>.
/// Если файла нет или имя не указано — иконка на розовом фоне.
class BuildingImage extends StatelessWidget {
  const BuildingImage({
    super.key,
    required this.image,
    required this.icon,
    required this.height,
    this.width,
    this.radius = 13,
    this.iconSize = 36,
  });

  final String image;
  final IconData icon;
  final double height;
  final double? width;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: kImageBg,
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: kBurgundy),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: image.isEmpty
            ? placeholder
            : Image.asset(
                'assets/images/buildings/$image',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => placeholder,
              ),
      ),
    );
  }
}

// ============================================================
// КАРТОЧКА ПОМЕЩЕНИЯ В СПИСКАХ
// ============================================================

class RoomResultCard extends StatelessWidget {
  const RoomResultCard({
    super.key,
    required this.room,
    required this.buildingName,
    required this.onTap,
  });

  final Room room;
  final String buildingName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: kIconBg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.meeting_room_outlined,
                    color: kBurgundy, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$buildingName, ${room.floor} этаж',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 22, color: kBurgundy),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ВСЕ КОРПУСА
// ============================================================

class AllBuildingsScreen extends StatelessWidget {
  final DataRepository repo;

  const AllBuildingsScreen({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Все корпуса')),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: repo.buildings.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final b = repo.buildings[i];
          return BuildingCard(
            name: b.name,
            address: b.address,
            description: b.type,
            icon: iconForBuilding(b),
                  image: b.image,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BuildingScreen(repo: repo, building: b),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// КАРТОЧКА КОРПУСА (экран)
// ============================================================

class BuildingScreen extends StatelessWidget {
  final DataRepository repo;
  final Building building;

  const BuildingScreen({super.key, required this.repo, required this.building});

  @override
  Widget build(BuildContext context) {
    final rooms = repo.roomsOfBuilding(building.id);

    return Scaffold(
      appBar: AppBar(title: Text(building.name)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          BuildingImage(
            image: building.image,
            icon: iconForBuilding(building),
            height: 200,
            radius: 18,
            iconSize: 64,
          ),
          const SizedBox(height: 16),
          _InfoRow(icon: Icons.place_outlined, text: building.address),
          if (building.hours.isNotEmpty)
            _InfoRow(icon: Icons.schedule, text: building.hours),
          if (building.type.isNotEmpty)
            _InfoRow(icon: Icons.category_outlined, text: building.type),
          if (building.note.isNotEmpty)
            _InfoRow(icon: Icons.info_outline, text: building.note),
          const SizedBox(height: 20),
          const Text(
            'Помещения и подразделения',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: kBurgundy,
            ),
          ),
          const SizedBox(height: 10),
          if (rooms.isEmpty) const Text('Пока ничего не добавлено'),
          for (final r in rooms)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RoomResultCard(
                room: r,
                buildingName: building.name,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        RoomScreen(repo: repo, room: r, building: building),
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
// КАРТОЧКА ПОМЕЩЕНИЯ (экран)
// ============================================================

class RoomScreen extends StatelessWidget {
  final DataRepository repo;
  final Room room;
  final Building? building;

  const RoomScreen({
    super.key,
    required this.repo,
    required this.room,
    required this.building,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(room.number.isEmpty ? room.name : room.number)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            room.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if (building != null)
            _InfoRow(icon: Icons.apartment, text: building!.name),
          _InfoRow(icon: Icons.stairs_outlined, text: '${room.floor} этаж'),
          if (room.type.isNotEmpty)
            _InfoRow(icon: Icons.category_outlined, text: room.type),
          if (room.hours.isNotEmpty)
            _InfoRow(icon: Icons.schedule, text: room.hours),
          if (room.description.isNotEmpty) ...[
            const SizedBox(height: 16),
            const _SectionTitle('Описание'),
            const SizedBox(height: 4),
            Text(room.description),
          ],
          const SizedBox(height: 16),
          const _SectionTitle('Как найти от центрального входа'),
          const SizedBox(height: 4),
          Text(room.howToFind.isEmpty
              ? 'Подсказка пока не добавлена'
              : room.howToFind),
          const SizedBox(height: 20),
          const _SectionTitle('Схема этажа'),
          const SizedBox(height: 8),
          PlanView(
            plan: repo.planForRoom(room),
            highlights: {room.id: kHighlightTarget},
            onOpen: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => FloorPlanScreen(
                  repo: repo,
                  buildingId: room.buildingId,
                  initialFloor: room.floor,
                  highlights: {room.id: kHighlightTarget},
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
// СХЕМА ЭТАЖА (пока картинка или заглушка)
// ============================================================

/// Содержимое схемы: картинка (png/jpg) или векторная схема (svg).
/// Для svg можно подсветить помещения: highlights = {id помещения: '#цвет'}.
/// Подсвечивается элемент схемы, у которого id совпадает с id помещения.
class PlanContent extends StatefulWidget {
  final String plan;
  final Map<String, String> highlights;
  final PlanOverlay? overlay;

  const PlanContent({
    super.key,
    required this.plan,
    this.highlights = const {},
    this.overlay,
  });

  @override
  State<PlanContent> createState() => _PlanContentState();
}

class _PlanContentState extends State<PlanContent> {
  Future<String>? _svg;

  bool get _isSvg => widget.plan.toLowerCase().endsWith('.svg');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PlanContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan != widget.plan) _load();
  }

  void _load() {
    _svg = _isSvg ? rootBundle.loadString('assets/plans/${widget.plan}') : null;
  }

  String _applyHighlights(String svg) {
    var out = svg;
    widget.highlights.forEach((id, color) {
      out = out.replaceFirst(
        'id="$id"',
        'id="$id" fill="$color" fill-opacity="0.35"',
      );
    });
    return out;
  }

  /// Добавляет в конец схемы линию маршрута и отметки.
  String _applyOverlay(String svg) {
    final overlay = widget.overlay;
    if (overlay == null || overlay.isEmpty) return svg;
    final i = svg.lastIndexOf('</svg>');
    if (i < 0) return svg;
    return svg.substring(0, i) + overlay.toSvg() + svg.substring(i);
  }

  double _aspectRatio(String svg) {
    final m = RegExp(r'viewBox="[\d.\-]+[ ,]+[\d.\-]+[ ,]+([\d.]+)[ ,]+([\d.]+)"')
        .firstMatch(svg);
    if (m == null) return 3.0;
    final w = double.tryParse(m.group(1)!) ?? 3.0;
    final h = double.tryParse(m.group(2)!) ?? 1.0;
    return h == 0 ? 3.0 : w / h;
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: 180,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kImageBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Text('Схема появится позже'),
    );

    if (widget.plan.isEmpty) return placeholder;

    if (_isSvg) {
      return FutureBuilder<String>(
        future: _svg,
        builder: (context, snap) {
          if (snap.hasError) return placeholder;
          if (!snap.hasData) {
            return const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final svg = _applyOverlay(_applyHighlights(snap.data!));
          return AspectRatio(
            aspectRatio: _aspectRatio(svg),
            child: SvgPicture.string(svg, fit: BoxFit.contain),
          );
        },
      );
    }

    return Image.asset(
      'assets/plans/${widget.plan}',
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}

/// Схема в карточке: нажатие открывает её на весь экран (там есть масштаб и этажи).
class PlanView extends StatelessWidget {
  final String plan;
  final Map<String, String> highlights;
  final PlanOverlay? overlay;
  final VoidCallback? onOpen;

  const PlanView({
    super.key,
    required this.plan,
    this.highlights = const {},
    this.overlay,
    this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: Colors.white,
        child: PlanContent(
          plan: plan,
          highlights: highlights,
          overlay: overlay,
        ),
      ),
    );

    if (onOpen == null || plan.isEmpty) return content;

    return GestureDetector(
      onTap: onOpen,
      child: Stack(
        children: [
          content,
          Positioned(
            right: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
              ),
              child: const Icon(Icons.open_in_full, size: 18, color: kBurgundy),
            ),
          ),
        ],
      ),
    );
  }
}

/// Схема с масштабом (щипок, двойное касание, кнопки), переключением этажей
/// и линией маршрута. Используется на экране «Маршрут» и в режиме «на весь экран».
class PlanViewer extends StatefulWidget {
  final DataRepository repo;
  final String buildingId;
  final List<int> floors; // этажи для переключателя, в нужном порядке
  final int initialFloor;
  final Map<String, String> highlights;
  final RoutePath? route;
  final String Function(int floor)? labelFor;

  /// Когда ключ меняется, схема возвращается на начальный этаж и масштаб.
  final Object? resetKey;

  const PlanViewer({
    super.key,
    required this.repo,
    required this.buildingId,
    required this.floors,
    required this.initialFloor,
    this.highlights = const {},
    this.route,
    this.labelFor,
    this.resetKey,
  });

  @override
  State<PlanViewer> createState() => _PlanViewerState();
}

class _PlanViewerState extends State<PlanViewer> {
  final TransformationController _controller = TransformationController();
  late int _floor = widget.initialFloor;
  Size _viewport = Size.zero;
  Offset _doubleTapPos = Offset.zero;

  @override
  void didUpdateWidget(PlanViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetKey != widget.resetKey ||
        oldWidget.initialFloor != widget.initialFloor) {
      _floor = widget.initialFloor;
      _reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _reset() => _controller.value = Matrix4.identity();

  /// Меняет масштаб вокруг точки [focal] (по умолчанию — центр экрана).
  void _zoom(double factor, [Offset? focal]) {
    final current = _controller.value.getMaxScaleOnAxis();
    final target = (current * factor).clamp(1.0, 8.0).toDouble();
    if (target <= 1.0001) {
      _reset();
      return;
    }
    final f = target / current;
    final c = focal ?? Offset(_viewport.width / 2, _viewport.height / 2);
    _controller.value = Matrix4.translationValues(c.dx, c.dy, 0) *
        Matrix4.diagonal3Values(f, f, 1) *
        Matrix4.translationValues(-c.dx, -c.dy, 0) *
        _controller.value;
  }

  void _onDoubleTap() {
    if (_controller.value.getMaxScaleOnAxis() > 1.1) {
      _reset();
    } else {
      _zoom(2.5, _doubleTapPos);
    }
  }

  @override
  Widget build(BuildContext context) {
    final floors = widget.floors;
    final floor = floors.contains(_floor) ? _floor : widget.initialFloor;
    final plan = widget.repo.planFor(widget.buildingId, floor) ?? '';
    final route = widget.route;
    final overlay = (route != null && route.buildingId == widget.buildingId)
        ? route.overlayFor(floor)
        : null;

    return Column(
      children: [
        if (floors.length > 1)
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                for (final f in floors)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(widget.labelFor?.call(f) ?? '$f этаж'),
                      selected: f == floor,
                      selectedColor: kIconBg,
                      onSelected: (_) {
                        setState(() => _floor = f);
                        _reset();
                      },
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              _viewport = constraints.biggest;
              return Stack(
                fit: StackFit.expand,
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: Colors.white),
                  ),
                  GestureDetector(
                    onDoubleTapDown: (d) => _doubleTapPos = d.localPosition,
                    onDoubleTap: _onDoubleTap,
                    child: InteractiveViewer(
                      transformationController: _controller,
                      minScale: 1,
                      maxScale: 8,
                      boundaryMargin: const EdgeInsets.all(24),
                      child: Center(
                        child: PlanContent(
                          key: ValueKey(plan),
                          plan: plan,
                          highlights: widget.highlights,
                          overlay: overlay,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Column(
                      children: [
                        _MapButton(icon: Icons.add, onTap: () => _zoom(1.6)),
                        const SizedBox(height: 8),
                        _MapButton(
                            icon: Icons.remove, onTap: () => _zoom(1 / 1.6)),
                        const SizedBox(height: 8),
                        _MapButton(
                            icon: Icons.center_focus_strong, onTap: _reset),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Схема на весь экран (открывается из карточки помещения).
class FloorPlanScreen extends StatelessWidget {
  final DataRepository repo;
  final String buildingId;
  final int initialFloor;
  final Map<String, String> highlights;
  final List<int> extraFloors;
  final RoutePath? route;

  const FloorPlanScreen({
    super.key,
    required this.repo,
    required this.buildingId,
    required this.initialFloor,
    this.highlights = const {},
    this.extraFloors = const [],
    this.route,
  });

  @override
  Widget build(BuildContext context) {
    final building = repo.buildingById(buildingId);
    final floors = (<int>{
      ...repo.floorsWithPlan(buildingId),
      ...extraFloors,
      initialFloor,
    }.toList()
      ..sort((a, b) => b.compareTo(a)));

    return Scaffold(
      appBar: AppBar(title: Text(building?.name ?? 'Схема этажа')),
      body: PlanViewer(
        repo: repo,
        buildingId: buildingId,
        floors: floors,
        initialFloor: initialFloor,
        highlights: highlights,
        route: route,
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: kBurgundy),
        onPressed: onTap,
      ),
    );
  }
}

// ============================================================
// ВСПОМОГАТЕЛЬНЫЕ ВИДЖЕТЫ
// ============================================================

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: kBurgundy,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: kBurgundy),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

// ============================================================
// МАРШРУТ: «Где вы сейчас» -> «Куда идти»
// ============================================================

class RouteStep {
  final IconData icon;
  final String text;

  const RouteStep(this.icon, this.text);
}

/// Пока это простые текстовые подсказки по этажам и корпусам.
/// Позже здесь появится поиск пути по графу здания (двери, коридоры, лестницы).
class RoutePlanner {
  static List<RouteStep> plan(
    DataRepository repo,
    Room from,
    Room to, {
    RoutePath? path,
  }) {
    if (from.id == to.id) {
      return const [RouteStep(Icons.check_circle_outline, 'Вы уже на месте')];
    }
    if (path != null) return _fromPath(path, from, to);

    final steps = <RouteStep>[];
    final fromBuilding = repo.buildingById(from.buildingId);
    final toBuilding = repo.buildingById(to.buildingId);

    if (from.buildingId != to.buildingId) {
      steps.add(RouteStep(
        Icons.logout,
        'Выйдите из корпуса «${fromBuilding?.name ?? from.buildingId}» '
        'и пройдите в корпус «${toBuilding?.name ?? to.buildingId}»',
      ));
      steps.add(RouteStep(
        Icons.stairs_outlined,
        'В корпусе «${toBuilding?.name ?? to.buildingId}» '
        'пройдите на ${to.floor} этаж',
      ));
    } else if (from.floor != to.floor) {
      final diff = (to.floor - from.floor).abs();
      final direction = to.floor > from.floor ? 'Поднимитесь' : 'Спуститесь';
      steps.add(RouteStep(
        Icons.stairs_outlined,
        '$direction с ${from.floor} на ${to.floor} этаж '
        '(на $diff ${_floorsWord(diff)})',
      ));
    } else {
      steps.add(RouteStep(
        Icons.directions_walk,
        'Оставайтесь на ${to.floor} этаже и идите к ${to.title}',
      ));
    }

    // Подсказка «Как найти» записана от центрального входа,
    // поэтому как шаг маршрута она годится только если вы стоите у входа.
    if (from.type == 'Вход' && to.howToFind.isNotEmpty) {
      steps.add(RouteStep(Icons.signpost_outlined, to.howToFind));
    }

    steps.add(RouteStep(Icons.flag_outlined, 'Вы на месте: ${to.title}'));
    return steps;
  }

  /// Шаги по маршруту, найденному в графе проходов.
  static List<RouteStep> _fromPath(RoutePath path, Room from, Room to) {
    final steps = <RouteStep>[
      RouteStep(
        Icons.logout,
        from.type == 'Вход'
            ? 'Начните от места «${from.title}»'
            : 'Выйдите из ${from.title} в коридор',
      ),
    ];

    final segs = path.segments;
    var i = 0;
    while (i + 1 < segs.length) {
      final a = segs[i];
      var j = i + 1;
      // Промежуточные этажи, где вы только проходите по той же лестнице, объединяем.
      while (j + 1 < segs.length &&
          segs[j].points.length == 1 &&
          segs[j].leavesVia == a.leavesVia) {
        j++;
      }
      final b = segs[j];
      final verb = b.floor > a.floor ? 'поднимитесь' : 'спуститесь';
      steps.add(RouteStep(
        Icons.stairs_outlined,
        'Дойдите до ${_stairsPhrase(a.leavesVia)} и $verb на ${b.floor} этаж',
      ));
      i = j;
    }

    steps.add(RouteStep(
      Icons.directions_walk,
      'Пройдите по коридору к ${to.title}',
    ));
    steps.add(RouteStep(Icons.flag_outlined, 'Вы на месте: ${to.title}'));
    return steps;
  }

  static String _stairsPhrase(String tag) => kStairsNames[tag] ?? 'лестницы';

  /// Ориентир «от центрального входа» для случая, когда старт не у входа.
  static String? entranceHint(Room from, Room to) {
    if (from.type == 'Вход' || to.howToFind.isEmpty) return null;
    return to.howToFind;
  }

  static String _floorsWord(int n) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return 'этаж';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 10 || mod100 >= 20)) {
      return 'этажа';
    }
    return 'этажей';
  }
}

class RouteScreen extends StatefulWidget {
  final DataRepository repo;

  const RouteScreen({super.key, required this.repo});

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  Room? _from;
  Room? _to;
  RoutePath? _path;
  bool _expanded = true; // развёрнута ли информационная зона

  void _recompute() {
    final from = _from;
    final to = _to;
    _path = (from != null && to != null && from.id != to.id)
        ? widget.repo.findRoute(from.id, to.id)
        : null;
  }

  Future<void> _pick({required bool isFrom}) async {
    final room = await Navigator.of(context).push<Room>(
      MaterialPageRoute(
        builder: (_) => PlacePickerScreen(
          repo: widget.repo,
          title: isFrom ? 'Где вы сейчас' : 'Куда идти',
        ),
      ),
    );
    if (!mounted || room == null) return;
    setState(() {
      if (isFrom) {
        _from = room;
      } else {
        _to = room;
      }
      _recompute();
    });
  }

  void _swap() {
    setState(() {
      final tmp = _from;
      _from = _to;
      _to = tmp;
      _recompute();
    });
  }

  @override
  Widget build(BuildContext context) {
    final from = _from;
    final to = _to;

    return Scaffold(
      appBar: AppBar(title: const Text('Маршрут')),
      // Порядок снизу вверх: сначала карта, затем панель — так тень панели
      // ложится поверх карты.
      body: Column(
        verticalDirection: VerticalDirection.up,
        children: [
          Expanded(child: _buildMap(from, to)),
          _buildPanel(from, to),
        ],
      ),
    );
  }

  // ---- Карта ----

  Widget _buildMap(Room? from, Room? to) {
    if (from == null || to == null) {
      return const ColoredBox(
        color: Colors.white,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Выберите, где вы находитесь и куда нужно попасть',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final path = _path;
    final sameBuilding = from.buildingId == to.buildingId;
    final buildingId = path?.buildingId ?? to.buildingId;

    final List<int> floors;
    if (path != null) {
      floors = path.floors;
    } else if (sameBuilding && from.floor != to.floor) {
      floors = [from.floor, to.floor];
    } else {
      floors = [to.floor];
    }

    String label(int f) {
      final i = floors.indexOf(f);
      if (floors.length > 1) {
        if (i == 0) return 'Старт · $f этаж';
        if (i == floors.length - 1) return 'Финиш · $f этаж';
      }
      return '$f этаж';
    }

    return PlanViewer(
      repo: widget.repo,
      buildingId: buildingId,
      floors: floors,
      initialFloor: path != null ? floors.first : floors.last,
      highlights: {
        to.id: kHighlightTarget,
        from.id: kHighlightStart,
      },
      route: path,
      labelFor: label,
      resetKey: '${from.id}>${to.id}',
    );
  }

  // ---- Информационная зона ----

  Widget _buildPanel(Room? from, Room? to) {
    final maxHeight = MediaQuery.of(context).size.height * 0.5;

    final Widget content;
    if (_expanded) {
      content = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: _buildPanelBody(from, to),
        ),
      );
    } else {
      content = InkWell(
        onTap: () => setState(() => _expanded = true),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Row(
            children: [
              const Icon(Icons.route, color: kBurgundy),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  (from != null && to != null)
                      ? '${from.title}  →  ${to.title}'
                      : 'Выберите, откуда и куда',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Material(
      color: Colors.white,
      elevation: 6,
      shadowColor: Colors.black38,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: content,
          ),
          // Ручка: нажатие или свайп сворачивают и разворачивают панель.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _expanded = !_expanded),
            onVerticalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v < -200) setState(() => _expanded = false);
              if (v > 200) setState(() => _expanded = true);
            },
            child: SizedBox(
              height: 30,
              width: double.infinity,
              child: Icon(
                _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelBody(Room? from, Room? to) {
    final steps = (from != null && to != null)
        ? RoutePlanner.plan(widget.repo, from, to, path: _path)
        : null;
    final hint =
        (from != null && to != null) ? RoutePlanner.entranceHint(from, to) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _PlaceField(
                    icon: Icons.my_location,
                    label: 'Где вы сейчас',
                    hint: 'Укажите аудиторию рядом с вами',
                    room: from,
                    onTap: () => _pick(isFrom: true),
                  ),
                  const SizedBox(height: 12),
                  _PlaceField(
                    icon: Icons.flag_outlined,
                    label: 'Куда идти',
                    hint: 'Укажите нужную аудиторию',
                    room: to,
                    onTap: () => _pick(isFrom: false),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Поменять местами',
              icon: const Icon(Icons.swap_vert, color: kBurgundy),
              onPressed: (from == null && to == null) ? null : _swap,
            ),
          ],
        ),
        if (steps != null) ...[
          const SizedBox(height: 16),
          const _SectionTitle('Как пройти'),
          const SizedBox(height: 4),
          for (final st in steps)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(st.icon, color: kBurgundy),
              title: Text(st.text),
            ),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Если идёте от центрального входа: $hint'),
            ),
          if (_path == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Линия маршрута на схеме появится, когда для этажа будет готов граф проходов.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ),
        ],
        const SizedBox(height: 4),
      ],
    );
  }
}

class _PlaceField extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final Room? room;
  final VoidCallback onTap;

  const _PlaceField({
    required this.icon,
    required this.label,
    required this.hint,
    required this.room,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = room;
    return InkWell(
      borderRadius: const BorderRadius.all(Radius.circular(16)),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: kBurgundy),
          filled: true,
          fillColor: kBackground,
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            borderSide: BorderSide.none,
          ),
        ),
        child: Text(
          r == null ? hint : '${r.title} · ${r.floor} этаж',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: r == null
              ? TextStyle(color: Theme.of(context).hintColor)
              : null,
        ),
      ),
    );
  }
}

/// Экран выбора помещения: поиск по номеру и названию, результат возвращается назад.
class PlacePickerScreen extends StatefulWidget {
  final DataRepository repo;
  final String title;

  const PlacePickerScreen({super.key, required this.repo, required this.title});

  @override
  State<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends State<PlacePickerScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = normalize(_query);
    final rooms = widget.repo.rooms
        .where((r) =>
            q.isEmpty ||
            normalize('${r.number} ${r.name} ${r.type}').contains(q))
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Material(
              elevation: 3,
              shadowColor: Colors.black26,
              borderRadius: BorderRadius.circular(18),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Номер или название',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: rooms.isEmpty
                ? const Center(child: Text('Ничего не найдено'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    itemCount: rooms.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final r = rooms[i];
                      return RoomResultCard(
                        room: r,
                        buildingName:
                            widget.repo.buildingById(r.buildingId)?.name ?? '',
                        onTap: () => Navigator.of(context).pop(r),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
