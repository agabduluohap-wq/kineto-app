import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';

/// Отдельный экран «Залы и тренировочные сессии Казахстана» (20 городов РК)
class KzGymsScreen extends StatelessWidget {
  final AppState state;
  final int initialTab; // 0 = Залы, 1 = Сессии

  const KzGymsScreen({
    super.key,
    required this.state,
    this.initialTab = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: KzGymsView(
          state: state,
          initialTab: initialTab,
          showBackButton: true,
        ),
      ),
    );
  }
}

/// Встраиваемый каталог 79+ залов и 50+ тренировочных сессий по всем 20 городам Казахстана
class KzGymsView extends StatefulWidget {
  final AppState state;
  final int initialTab;
  final bool showBackButton;

  const KzGymsView({
    super.key,
    required this.state,
    this.initialTab = 0,
    this.showBackButton = false,
  });

  @override
  State<KzGymsView> createState() => _KzGymsViewState();
}

class _KzGymsViewState extends State<KzGymsView> {
  late int _innerTab = widget.initialTab; // 0 = Залы, 1 = Сессии
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = KzGymsDatabase.catAll;
  String _selectedSport = 'Все';
  bool _only1Fit = false;
  bool _only24h = false;
  bool _onlyFavGyms = false;
  bool _onlyBookedSessions = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCityPickerSheet() {
    final searchCityCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = searchCityCtrl.text.trim().toLowerCase();
          final allOptions = [
            KzGymsDatabase.allCitiesLabel,
            ...KzGymsDatabase.cities,
          ].where((c) => q.isEmpty || c.toLowerCase().contains(q)).toList();

          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.78,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withAlpha(110),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: Row(
                    children: [
                      const Text('🇰🇿', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Выбери город Казахстана',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Text(
                        '${KzGymsDatabase.cities.length} городов',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: searchCityCtrl,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Найти город (Алматы, Астана, Шымкент…)',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: allOptions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, i) {
                      final city = allOptions[i];
                      final isAll = city == KzGymsDatabase.allCitiesLabel;
                      final gymsCount = isAll
                          ? widget.state.allKzGyms.length
                          : widget.state.allKzGyms
                              .where((g) => g.city == city)
                              .length;
                      final sessCount = isAll
                          ? widget.state.allKzSessions.length
                          : widget.state.allKzSessions
                              .where((s) => s.city == city)
                              .length;
                      final selected = widget.state.selectedKzCity == city;

                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected
                                ? AppColors.primaryLime
                                : Theme.of(ctx).colorScheme.outline,
                          ),
                        ),
                        tileColor: selected
                            ? AppColors.primaryLime.withAlpha(28)
                            : null,
                        leading: Text(
                          isAll ? '🇰🇿' : '📍',
                          style: const TextStyle(fontSize: 20),
                        ),
                        title: Text(
                          city,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '$gymsCount залов • $sessCount тренировочных сессий',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: selected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primaryLime,
                              )
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.state.setSelectedKzCity(city);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(searchCityCtrl.dispose);
  }

  void _openGymDetailsSheet(KzGym gym) {
    final gymSessions = widget.state.allKzSessions
        .where((s) => s.gymId == gym.id || (s.city == gym.city && s.gymName == gym.name))
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: widget.state,
        builder: (ctx, _) {
          final isFav = widget.state.isGymFavorite(gym.id);
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            builder: (_, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withAlpha(110),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: gym.accentColor.withAlpha(38),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: gym.accentColor.withAlpha(120)),
                      ),
                      child: Text(gym.emoji, style: const TextStyle(fontSize: 28)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            gym.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            '📍 ${gym.city}, ${gym.address}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => widget.state.toggleFavoriteGym(gym.id),
                      icon: Icon(
                        isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFav ? const Color(0xFFFF3040) : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Бейджи: рейтинг, 1Fit, 24/7, цена
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _GymBadge(
                      text: '★ ${gym.rating.toStringAsFixed(1)} (${gym.reviewsCount})',
                      color: AppColors.morningAmber,
                    ),
                    _GymBadge(
                      text: gym.pricePerMonthKzt == 0
                          ? 'Бесплатно'
                          : '${KzGymsDatabase.formatKzt(gym.pricePerMonthKzt)} / мес',
                      color: AppColors.primaryLime,
                    ),
                    if (gym.singleVisitKzt > 0)
                      _GymBadge(
                        text: 'Разово: ${KzGymsDatabase.formatKzt(gym.singleVisitKzt)}',
                        color: AppColors.xpBlue,
                      ),
                    if (gym.supports1Fit)
                      const _GymBadge(
                        text: '✓ Работает по 1Fit',
                        color: Color(0xFF10B981),
                      ),
                    if (gym.is24Hours)
                      const _GymBadge(
                        text: '🌙 Открыт 24/7',
                        color: AppColors.impulsePurple,
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                Text(
                  gym.description,
                  style: const TextStyle(fontSize: 14, height: 1.45),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 17, color: AppColors.xpBlue),
                    const SizedBox(width: 6),
                    Text(
                      'Режим работы: ${gym.openHours}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.phone_outlined, size: 17, color: AppColors.primaryLime),
                    const SizedBox(width: 6),
                    Text(
                      gym.phone,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                const Text(
                  'Удобства и направления',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final sp in gym.sports)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          sp,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    for (final am in gym.amenities)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          '• $am',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // Кнопки: Скопировать для 2ГИС | Позвонить / Скопировать номер
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: gym.twoGisSearchQuery),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '🗺️ Адрес «${gym.name}, ${gym.address}» скопирован для 2ГИС!',
                              ),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.map_rounded, size: 18),
                        label: const Text(
                          'Адрес в 2ГИС',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: gym.phone));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('📞 Номер ${gym.phone} скопирован!'),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: const Text(
                          'Телефон',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),

                if (gymSessions.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    '📅 Ближайшие сессии в этом зале (${gymSessions.length})',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final s in gymSessions)
                    _SessionCard(
                      state: widget.state,
                      session: s,
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _openAddPlaceOrSessionDialog() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Добавить в базу Казахстана 🇰🇿',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryLime,
                  child: Icon(Icons.fitness_center_rounded, color: AppColors.darkBg),
                ),
                title: const Text(
                  'Добавить свой зал / секцию',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('Появится в списке выбранного города РК'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAddGymSheet();
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.xpBlue,
                  child: Icon(Icons.event_available_rounded, color: AppColors.darkBg),
                ),
                title: const Text(
                  'Создать открытую тренировочную сессию',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('Люди в твоём городе смогут записаться в 1 клик'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAddSessionSheet();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddGymSheet() {
    final nameCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '18000');
    final phoneCtrl = TextEditingController(text: '+7 (700) ');
    String city = KzGymsDatabase.cities.contains(widget.state.selectedKzCity)
        ? widget.state.selectedKzCity
        : 'Алматы';
    String cat = KzGymsDatabase.catFitness;
    bool has1Fit = true;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🏋️ Добавить зал / клуб',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Название зала / клуба',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: city,
                  decoration: InputDecoration(
                    labelText: 'Город Казахстана',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: KzGymsDatabase.cities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => city = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: cat,
                  decoration: InputDecoration(
                    labelText: 'Категория',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: KzGymsDatabase.categories
                      .where((c) => c != KzGymsDatabase.catAll)
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => cat = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addrCtrl,
                  decoration: InputDecoration(
                    labelText: 'Адрес (улица, дом)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Абонемент (₸/мес)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        decoration: InputDecoration(
                          labelText: 'Телефон',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Работает по 1Fit'),
                  value: has1Fit,
                  onChanged: (v) => setModalState(() => has1Fit = v),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (nameCtrl.text.trim().isEmpty) return;
                      final price = int.tryParse(priceCtrl.text.trim()) ?? 18000;
                      widget.state.addCustomKzGym(
                        KzGym(
                          id: 'gym_u_${DateTime.now().microsecondsSinceEpoch}',
                          name: nameCtrl.text.trim(),
                          city: city,
                          address: addrCtrl.text.trim().isEmpty
                              ? 'Центр города'
                              : addrCtrl.text.trim(),
                          category: cat,
                          sports: const ['Силовые', 'Функционал'],
                          rating: 5.0,
                          reviewsCount: 1,
                          pricePerMonthKzt: price,
                          singleVisitKzt: (price / 7).round(),
                          supports1Fit: has1Fit,
                          phone: phoneCtrl.text.trim(),
                          amenities: [
                            if (has1Fit) '1Fit',
                            'Душ',
                            'Добавлено сообществом',
                          ],
                          emoji: '🏋️',
                          accentColorValue: 0xFFC8FF00,
                          description:
                              'Клуб добавлен пользователем Kineto в городе $city.',
                          isCustom: true,
                        ),
                      );
                      Navigator.pop(ctx);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryLime,
                      foregroundColor: AppColors.darkBg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Сохранить зал',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      addrCtrl.dispose();
      priceCtrl.dispose();
      phoneCtrl.dispose();
    });
  }

  void _showAddSessionSheet() {
    final titleCtrl = TextEditingController();
    final gymCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '19:30');
    final priceCtrl = TextEditingController(text: 'Бесплатно / 1Fit');
    String city = KzGymsDatabase.cities.contains(widget.state.selectedKzCity)
        ? widget.state.selectedKzCity
        : 'Алматы';
    String sport = allSportsList.first;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '📅 Создать тренировочную сессию',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Название сессии',
                    hintText: 'Напр. Открытый спарринг / Утренний бег 5 км',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: city,
                        decoration: InputDecoration(
                          labelText: 'Город',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items: KzGymsDatabase.cities
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => city = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: sport,
                        decoration: InputDecoration(
                          labelText: 'Спорт',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items: allSportsList
                            .map((sp) => DropdownMenuItem(value: sp, child: Text(sp)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => sport = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: gymCtrl,
                  decoration: InputDecoration(
                    labelText: 'Зал или локация',
                    hintText: 'Напр. Invictus Go / Парк Первого Президента',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: timeCtrl,
                        decoration: InputDecoration(
                          labelText: 'Время',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        decoration: InputDecoration(
                          labelText: 'Стоимость',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (titleCtrl.text.trim().isEmpty) return;
                      widget.state.addCustomKzSession(
                        KzTrainingSession(
                          id: 'sess_u_${DateTime.now().microsecondsSinceEpoch}',
                          gymId: 'custom',
                          gymName: gymCtrl.text.trim().isEmpty
                              ? 'Открытая площадка'
                              : gymCtrl.text.trim(),
                          city: city,
                          address: city,
                          title: titleCtrl.text.trim(),
                          sport: sport,
                          coachName: widget.state.userName,
                          dayLabel: 'Сегодня',
                          timeLabel: timeCtrl.text.trim().isEmpty
                              ? '19:30'
                              : timeCtrl.text.trim(),
                          priceLabel: priceCtrl.text.trim(),
                          spotsLeft: 10,
                          totalSpots: 12,
                          emoji: '⚡',
                          isCustom: true,
                        ),
                      );
                      setState(() => _innerTab = 1);
                      Navigator.pop(ctx);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryLime,
                      foregroundColor: AppColors.darkBg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Опубликовать сессию',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      titleCtrl.dispose();
      gymCtrl.dispose();
      timeCtrl.dispose();
      priceCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accent = isDark ? AppColors.primaryLime : const Color(0xFF111827);

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final city = widget.state.selectedKzCity;
        final isAllCities = city == KzGymsDatabase.allCitiesLabel;
        final q = _searchCtrl.text.trim().toLowerCase();

        final filteredGyms = widget.state.allKzGyms.where((g) {
          if (!isAllCities && g.city != city) return false;
          if (_selectedCategory != KzGymsDatabase.catAll &&
              g.category != _selectedCategory) {
            return false;
          }
          if (_only1Fit && !g.supports1Fit) return false;
          if (_only24h && !g.is24Hours) return false;
          if (_onlyFavGyms && !widget.state.isGymFavorite(g.id)) return false;
          if (q.isNotEmpty) {
            return g.name.toLowerCase().contains(q) ||
                g.city.toLowerCase().contains(q) ||
                g.address.toLowerCase().contains(q) ||
                g.sports.any((sp) => sp.toLowerCase().contains(q)) ||
                g.amenities.any((am) => am.toLowerCase().contains(q));
          }
          return true;
        }).toList();

        final filteredSessions = widget.state.allKzSessions.where((s) {
          if (!isAllCities && s.city != city) return false;
          if (_selectedSport != 'Все' && s.sport != _selectedSport) return false;
          if (_onlyBookedSessions && !widget.state.isSessionBooked(s.id)) {
            return false;
          }
          if (q.isNotEmpty) {
            return s.title.toLowerCase().contains(q) ||
                s.gymName.toLowerCase().contains(q) ||
                s.city.toLowerCase().contains(q) ||
                s.coachName.toLowerCase().contains(q) ||
                s.sport.toLowerCase().contains(q);
          }
          return true;
        }).toList();

        return Column(
          children: [
            // 1. Шапка: Выбор города РК + кнопка «+ Добавить»
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Row(
                children: [
                  if (widget.showBackButton) ...[
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 2),
                  ],
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _openCityPickerSheet,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.xpBlue.withAlpha(120),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Text('🇰🇿', style: TextStyle(fontSize: 18)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    city,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '20 городов РК • нажми чтобы сменить',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: secondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down_rounded),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _openAddPlaceOrSessionDialog,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: isDark ? AppColors.darkBg : Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Добавить',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Поиск по залам, адресам, тренерам и сессиям
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Поиск: World Class, Invictus, бокс, бассейн…',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchCtrl.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                        ),
                  filled: true,
                  fillColor: elevated,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: border),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // 3. Переключатель: Залы и клубы | Тренировочные сессии
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 0,
                      icon: const Icon(Icons.fitness_center_rounded, size: 17),
                      label: Text(
                        'Залы (${filteredGyms.length})',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: const Icon(Icons.calendar_month_rounded, size: 17),
                      label: Text(
                        'Сессии (${filteredSessions.length})',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                  selected: {_innerTab},
                  onSelectionChanged: (s) {
                    HapticFeedback.selectionClick();
                    setState(() => _innerTab = s.first);
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),

            // 4. Фильтры для активной вкладки
            if (_innerTab == 0)
              SizedBox(
                height: 38,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final c in KzGymsDatabase.categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            c,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _selectedCategory == c
                                  ? (isDark ? AppColors.darkBg : Colors.white)
                                  : null,
                            ),
                          ),
                          selected: _selectedCategory == c,
                          selectedColor: accent,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = c),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text(
                          '1Fit',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        selected: _only1Fit,
                        onSelected: (v) => setState(() => _only1Fit = v),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text(
                          '24/7',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        selected: _only24h,
                        onSelected: (v) => setState(() => _only24h = v),
                      ),
                    ),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        '❤️ (${widget.state.favoriteGymIds.length})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      selected: _onlyFavGyms,
                      onSelected: (v) => setState(() => _onlyFavGyms = v),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: 38,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          '✓ Мои записи (${widget.state.bookedSessionIds.length})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        selected: _onlyBookedSessions,
                        onSelected: (v) =>
                            setState(() => _onlyBookedSessions = v),
                      ),
                    ),
                    for (final sp in ['Все', ...allSportsList])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            sp,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _selectedSport == sp
                                  ? (isDark ? AppColors.darkBg : Colors.white)
                                  : null,
                            ),
                          ),
                          selected: _selectedSport == sp,
                          selectedColor: accent,
                          onSelected: (_) =>
                              setState(() => _selectedSport = sp),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),

            // 5. Основной список залов ИЛИ тренировочных сессий
            Expanded(
              child: _innerTab == 0
                  ? (filteredGyms.isEmpty
                      ? _EmptyFilterNotice(
                          text: 'В этом фильтре залов не найдено',
                          onReset: () => setState(() {
                            _selectedCategory = KzGymsDatabase.catAll;
                            _only1Fit = false;
                            _only24h = false;
                            _onlyFavGyms = false;
                            _searchCtrl.clear();
                          }),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 90),
                          cacheExtent: 350,
                          itemCount: filteredGyms.length,
                          itemBuilder: (context, idx) {
                            final gym = filteredGyms[idx];
                            final isFav = widget.state.isGymFavorite(gym.id);
                            return RepaintBoundary(
                              child: _GymCard(
                                gym: gym,
                                isFavorite: isFav,
                                isDark: isDark,
                                surface: surface,
                                border: border,
                                secondary: secondary,
                                onTap: () => _openGymDetailsSheet(gym),
                                onToggleFavorite: () {
                                  HapticFeedback.selectionClick();
                                  widget.state.toggleFavoriteGym(gym.id);
                                },
                              ),
                            );
                          },
                        ))
                  : (filteredSessions.isEmpty
                      ? _EmptyFilterNotice(
                          text: 'В этом фильтре сессий не найдено',
                          onReset: () => setState(() {
                            _selectedSport = 'Все';
                            _onlyBookedSessions = false;
                            _searchCtrl.clear();
                          }),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 90),
                          cacheExtent: 350,
                          itemCount: filteredSessions.length,
                          itemBuilder: (context, idx) => RepaintBoundary(
                            child: _SessionCard(
                              state: widget.state,
                              session: filteredSessions[idx],
                            ),
                          ),
                        )),
            ),
          ],
        );
      },
    );
  }
}

class _GymCard extends StatelessWidget {
  final KzGym gym;
  final bool isFavorite;
  final bool isDark;
  final Color surface;
  final Color border;
  final Color secondary;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  const _GymCard({
    required this.gym,
    required this.isFavorite,
    required this.isDark,
    required this.surface,
    required this.border,
    required this.secondary,
    required this.onTap,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: gym.accentColor.withAlpha(34),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: gym.accentColor.withAlpha(110)),
                    ),
                    child: Text(gym.emoji, style: const TextStyle(fontSize: 23)),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          gym.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '📍 ${gym.city} • ${gym.address}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: onToggleFavorite,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 20,
                        color: isFavorite ? const Color(0xFFFF3040) : secondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _GymBadge(
                    text: '★ ${gym.rating.toStringAsFixed(1)}',
                    color: AppColors.morningAmber,
                  ),
                  _GymBadge(
                    text: gym.pricePerMonthKzt == 0
                        ? 'Бесплатно'
                        : '${KzGymsDatabase.formatKzt(gym.pricePerMonthKzt)}/мес',
                    color: isDark ? AppColors.primaryLime : const Color(0xFF15803D),
                  ),
                  if (gym.supports1Fit)
                    const _GymBadge(
                      text: '1Fit',
                      color: Color(0xFF10B981),
                    ),
                  if (gym.is24Hours)
                    const _GymBadge(
                      text: '24/7',
                      color: AppColors.impulsePurple,
                    ),
                  for (final sp in gym.sports.take(3))
                    _GymBadge(
                      text: sp,
                      color: AppColors.xpBlue,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      gym.amenities.take(3).join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    'Подробнее →',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppColors.primaryLime : const Color(0xFF111827),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final AppState state;
  final KzTrainingSession session;

  const _SessionCard({
    required this.state,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final isBooked = state.isSessionBooked(session.id);
    final spotsNow =
        (session.spotsLeft - (isBooked ? 1 : 0)).clamp(0, session.totalSpots);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isBooked ? AppColors.primaryLime : border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Время и день слева
                Container(
                  width: 68,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  decoration: BoxDecoration(
                    color: elevated,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        session.timeLabel,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${session.durationMin} мин',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        session.dayLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.xpBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            session.emoji,
                            style: const TextStyle(fontSize: 15),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${session.sport} • ${session.level}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.xpBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        session.title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '🏢 ${session.gymName} (${session.city}, ${session.address})',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '👤 Тренер: ${session.coachName}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.priceLabel,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: isDark
                              ? AppColors.primaryLime
                              : const Color(0xFF15803D),
                        ),
                      ),
                      Text(
                        'Свободно: $spotsNow из ${session.totalSpots} мест',
                        style: TextStyle(
                          fontSize: 11,
                          color: secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    final bookedNow = state.toggleBookKzSession(session);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          bookedNow
                              ? '✅ Ты записан на «${session.title}» (${session.timeLabel}, ${session.city})! +10 XP'
                              : 'Запись на «${session.title}» отменена.',
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: isBooked
                        ? AppColors.xpBlue
                        : (isDark ? AppColors.primaryLime : const Color(0xFF111827)),
                    foregroundColor: isBooked
                        ? AppColors.darkBg
                        : (isDark ? AppColors.darkBg : Colors.white),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  icon: Icon(
                    isBooked ? Icons.check_circle_rounded : Icons.bolt_rounded,
                    size: 16,
                  ),
                  label: Text(
                    isBooked ? 'Записан' : 'Записаться',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GymBadge extends StatelessWidget {
  final String text;
  final Color color;

  const _GymBadge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withAlpha(26),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(85)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _EmptyFilterNotice extends StatelessWidget {
  final String text;
  final VoidCallback onReset;

  const _EmptyFilterNotice({required this.text, required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🇰🇿', style: TextStyle(fontSize: 36)),
          const SizedBox(height: 8),
          Text(
            text,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onReset,
            child: const Text('Сбросить фильтры'),
          ),
        ],
      ),
    );
  }
}
