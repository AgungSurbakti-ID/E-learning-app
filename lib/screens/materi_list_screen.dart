// lib/screens/materi_list_screen.dart
// ═══════════════════════════════════════════════════════════════
//  NEXUS LEARN — Premium Materi List Screen
//  Design: Deep Navy × Editorial Cards × Micro-interactions
// ═══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../models/materi_model.dart';
import '../services/data_service.dart';
import '../utils/app_theme.dart';
import 'tambah_materi_screen.dart';
import 'detail_materi_screen.dart';

class MateriListScreen extends StatefulWidget {
  final UserModel user;
  const MateriListScreen({super.key, required this.user});

  @override
  State<MateriListScreen> createState() => _MateriListScreenState();
}

class _MateriListScreenState extends State<MateriListScreen>
    with SingleTickerProviderStateMixin {
  final _dataService = DataService();
  List<MateriModel> _materiList = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showSearch = false;
  late AnimationController _fabAnim;

  @override
  void initState() {
    super.initState();
    _fabAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..forward();
    _loadMateri();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _fabAnim.dispose();
    super.dispose();
  }

  Future<void> _loadMateri() async {
    setState(() => _isLoading = true);
    final list = await _dataService.getMateriList();
    if (!mounted) return;
    setState(() {
      _materiList = list;
      _isLoading = false;
    });
  }

  List<MateriModel> get _filteredMateri {
    if (_searchQuery.isEmpty) return _materiList;
    return _materiList
        .where((m) =>
            m.judulMateri.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            m.mataKuliah.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            m.dosenNama.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  Future<void> _deleteMateri(MateriModel materi) async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.72),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.cardNavy,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x26FFFFFF), width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.roseAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: AppTheme.roseAccent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text('Hapus Materi',
                      style: TextStyle(
                          color: AppTheme.textWhite,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Hapus "${materi.judulMateri}"? Tindakan ini tidak dapat dibatalkan.',
                style: const TextStyle(
                    color: AppTheme.textSoft, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceNavy,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                              color: const Color(0x26FFFFFF), width: 1),
                        ),
                        child: const Center(
                          child: Text('Batal',
                              style: TextStyle(
                                  color: AppTheme.textSoft,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          gradient: AppTheme.roseGradient,
                          borderRadius: BorderRadius.circular(11),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.roseAccent.withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Text('Hapus',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirm == true) {
      await _dataService.deleteMateri(materi.id);
      _loadMateri();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDosen = widget.user.role == 'dosen';
    final top = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppTheme.deepNavy,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────
          _MateriHeader(
            isDosen: isDosen,
            topPad: top,
            showSearch: _showSearch,
            searchCtrl: _searchCtrl,
            onSearchToggle: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchQuery = '';
                  _searchCtrl.clear();
                }
              });
            },
            onSearchChanged: (v) => setState(() => _searchQuery = v),
            totalCount: _filteredMateri.length,
          ),

          // ── Content ─────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const _LoadingState()
                : _filteredMateri.isEmpty
                    ? _EmptyState(isDosen: isDosen)
                    : RefreshIndicator(
                        onRefresh: _loadMateri,
                        color: AppTheme.indigoPrimary,
                        backgroundColor: AppTheme.surfaceNavy,
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                          itemCount: _filteredMateri.length,
                          itemBuilder: (context, index) {
                            final materi = _filteredMateri[index];
                            return _MateriCard(
                              materi: materi,
                              isDosen: isDosen,
                              currentUserId: widget.user.id,
                              index: index,
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  PageRouteBuilder(
                                    pageBuilder: (_, a, __) =>
                                        DetailMateriScreen(
                                            materi: materi, user: widget.user),
                                    transitionsBuilder: (_, anim, __, child) =>
                                        SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(1, 0),
                                        end: Offset.zero,
                                      ).animate(CurvedAnimation(
                                          parent: anim,
                                          curve: Curves.easeOutCubic)),
                                      child: child,
                                    ),
                                    transitionDuration:
                                        const Duration(milliseconds: 350),
                                  ),
                                );
                                _loadMateri();
                              },
                              onDelete:
                                  isDosen && materi.dosenId == widget.user.id
                                      ? () => _deleteMateri(materi)
                                      : null,
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),

      // ── FAB ─────────────────────────────────────────────────
      floatingActionButton: isDosen
          ? ScaleTransition(
              scale: _fabAnim,
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppTheme.indigoGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppTheme.glowShadow,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder: (_, a, __) =>
                              TambahMateriScreen(user: widget.user),
                          transitionsBuilder: (_, anim, __, child) =>
                              SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 1),
                              end: Offset.zero,
                            ).animate(CurvedAnimation(
                                parent: anim, curve: Curves.easeOutCubic)),
                            child: child,
                          ),
                          transitionDuration: const Duration(milliseconds: 400),
                        ),
                      );
                      _loadMateri();
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.add_rounded,
                              color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Tambah Materi',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  MATERI HEADER
// ═══════════════════════════════════════════════════════════════
class _MateriHeader extends StatelessWidget {
  final bool isDosen;
  final double topPad;
  final bool showSearch;
  final TextEditingController searchCtrl;
  final VoidCallback onSearchToggle;
  final ValueChanged<String> onSearchChanged;
  final int totalCount;

  const _MateriHeader({
    required this.isDosen,
    required this.topPad,
    required this.showSearch,
    required this.searchCtrl,
    required this.onSearchToggle,
    required this.onSearchChanged,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 16),
      decoration: const BoxDecoration(
        color: AppTheme.richNavy,
        border: Border(
          bottom: BorderSide(color: Color(0x1AFFFFFF), width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Materi',
                      style: TextStyle(
                        color: AppTheme.textWhite,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isDosen
                          ? 'Kelola bahan ajar kamu'
                          : '$totalCount materi tersedia',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              // Search toggle button
              GestureDetector(
                onTap: onSearchToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: showSearch
                        ? AppTheme.indigoPrimary.withOpacity(0.2)
                        : AppTheme.surfaceNavy,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: showSearch
                          ? AppTheme.indigoPrimary.withOpacity(0.5)
                          : const Color(0x1AFFFFFF),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    showSearch ? Icons.close_rounded : Icons.search_rounded,
                    color:
                        showSearch ? AppTheme.indigoLight : AppTheme.textMuted,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),

          // Search bar (animated)
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: showSearch
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: TextField(
                      controller: searchCtrl,
                      onChanged: onSearchChanged,
                      autofocus: true,
                      style: const TextStyle(
                          color: AppTheme.textWhite, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Cari judul, mata kuliah, dosen...',
                        hintStyle: const TextStyle(
                            color: AppTheme.textDim, fontSize: 14),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppTheme.textMuted, size: 20),
                        filled: true,
                        fillColor: AppTheme.surfaceNavy,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color(0x26FFFFFF), width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color(0x26FFFFFF), width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppTheme.indigoPrimary, width: 2),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  MATERI CARD — Premium list item
// ═══════════════════════════════════════════════════════════════
class _MateriCard extends StatefulWidget {
  final MateriModel materi;
  final bool isDosen;
  final String currentUserId;
  final int index;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _MateriCard({
    required this.materi,
    required this.isDosen,
    required this.currentUserId,
    required this.index,
    required this.onTap,
    this.onDelete,
  });

  @override
  State<_MateriCard> createState() => _MateriCardState();
}

class _MateriCardState extends State<_MateriCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  // Cycle through accent colors per card index
  static const _colors = [
    AppTheme.indigoPrimary,
    AppTheme.cyanAccent,
    AppTheme.violetAccent,
    AppTheme.emeraldAccent,
    AppTheme.amberAccent,
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 350 + widget.index * 50),
    );
    _scale = Tween<double>(begin: 0.94, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _fade = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color get _accentColor => _colors[widget.index % _colors.length];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => FadeTransition(
        opacity: _fade,
        child: ScaleTransition(scale: _scale, child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceNavy,
              borderRadius: BorderRadius.circular(18),
              border: const Border.fromBorderSide(
                  BorderSide(color: Color(0x1AFFFFFF), width: 1)),
              boxShadow: AppTheme.subtleShadow,
            ),
            child: Column(
              children: [
                // Color accent top bar
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_accentColor, _accentColor.withOpacity(0.3)],
                    ),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(18)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: _accentColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: _accentColor.withOpacity(0.2), width: 1),
                        ),
                        child: Icon(Icons.auto_stories_rounded,
                            color: _accentColor, size: 24),
                      ),
                      const SizedBox(width: 14),

                      // Content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Subject chip + delete button
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: _accentColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: _accentColor.withOpacity(0.25),
                                        width: 1),
                                  ),
                                  child: Text(
                                    widget.materi.mataKuliah,
                                    style: TextStyle(
                                      color: _accentColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                if (widget.onDelete != null)
                                  GestureDetector(
                                    onTap: widget.onDelete,
                                    child: Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: AppTheme.roseAccent
                                            .withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: AppTheme.roseAccent
                                              .withOpacity(0.2),
                                          width: 1,
                                        ),
                                      ),
                                      child: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppTheme.roseAccent,
                                          size: 15),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Title
                            Text(
                              widget.materi.judulMateri,
                              style: const TextStyle(
                                color: AppTheme.textWhite,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),

                            // Description
                            Text(
                              widget.materi.deskripsi,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Footer meta
                            Row(
                              children: [
                                const Icon(Icons.person_outline_rounded,
                                    size: 13, color: AppTheme.textMuted),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    widget.materi.dosenNama,
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: AppTheme.textDim,
                                    shape: BoxShape.circle,
                                  ),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                ),
                                const Icon(Icons.calendar_today_outlined,
                                    size: 11, color: AppTheme.textMuted),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat('dd MMM yyyy')
                                      .format(widget.materi.tanggalUpload),
                                  style: const TextStyle(
                                    color: AppTheme.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom action hint
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(
                        top: BorderSide(color: Color(0x1AFFFFFF), width: 1)),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'Lihat detail materi',
                        style: TextStyle(
                          color: _accentColor.withOpacity(0.8),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_forward_rounded,
                          color: _accentColor.withOpacity(0.8), size: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  EMPTY STATE
// ═══════════════════════════════════════════════════════════════
class _EmptyState extends StatelessWidget {
  final bool isDosen;
  const _EmptyState({required this.isDosen});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: AppTheme.indigoPrimary.withOpacity(0.08),
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppTheme.indigoPrimary.withOpacity(0.15),
                    width: 1.5),
              ),
              child: const Icon(Icons.auto_stories_outlined,
                  size: 40, color: AppTheme.textDim),
            ),
            const SizedBox(height: 20),
            const Text(
              'Belum Ada Materi',
              style: TextStyle(
                color: AppTheme.textWhite,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isDosen
                  ? 'Mulai tambahkan materi pertamamu\nuntuk mahasiswa.'
                  : 'Materi belum tersedia.\nCoba lagi nanti.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 13,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  LOADING STATE — shimmer-like skeleton
// ═══════════════════════════════════════════════════════════════
class _LoadingState extends StatefulWidget {
  const _LoadingState();

  @override
  State<_LoadingState> createState() => _LoadingStateState();
}

class _LoadingStateState extends State<_LoadingState>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      itemCount: 4,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (_, i) => AnimatedBuilder(
        animation: _anim,
        builder: (_, __) => Opacity(
          opacity: _anim.value,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceNavy,
              borderRadius: BorderRadius.circular(18),
              border: const Border.fromBorderSide(
                  BorderSide(color: Color(0x1AFFFFFF), width: 1)),
            ),
            child: Column(
              children: [
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppTheme.textDim,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(18)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Skeleton(width: 50, height: 50, radius: 14),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Skeleton(width: 80, height: 18, radius: 6),
                            const SizedBox(height: 8),
                            _Skeleton(
                                width: double.infinity, height: 14, radius: 6),
                            const SizedBox(height: 6),
                            _Skeleton(width: 200, height: 12, radius: 6),
                            const SizedBox(height: 10),
                            _Skeleton(width: 160, height: 11, radius: 6),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 38,
                  decoration: const BoxDecoration(
                    border: Border(
                        top: BorderSide(color: Color(0x1AFFFFFF), width: 1)),
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(18)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const _Skeleton(
      {required this.width, required this.height, required this.radius});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.textDim,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
