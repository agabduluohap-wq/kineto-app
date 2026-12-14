import 'exercise_3d_choreography.dart';
import 'workout_models.dart';

class ExerciseGuide {
  final String startPosition;
  final List<String> steps;
  final String breathing;
  final String commonMistake;
  final String easierTip;
  final String? verifiedGifAsset;

  const ExerciseGuide({
    required this.startPosition,
    required this.steps,
    required this.breathing,
    required this.commonMistake,
    required this.easierTip,
    this.verifiedGifAsset,
  });

  /// Точный 1-к-1 маппинг на 176 визуально проверенных студийных анатомических GIF:
  /// - 121 анатомический GIF (пресс, жиросжигание, ягодицы, силовые, функционал, кроссфит, растяжка, кардио)
  /// - 55 студийных 2-атлетных и сольных GIF (Дзюдо, Вольная борьба, Бокс, MMA, Йога, Растяжка)
  static String? verifiedGifFor(ExerciseItem ex) {
    final low = ex.name.toLowerCase();

    // === 1. РАСТЯЖКА И ЙОГА (проверяем ПЕРВЫМИ, чтобы растяжка/йога не перехватывались силовыми!) ===
    if (low.contains('ролле') || low.contains('мфр')) {
      return 'assets/exercises/strch_foam_roller.webp';
    }
    if (low.contains('лягушк') || low.contains('мандукасан')) {
      return 'assets/exercises/strch_frog.webp';
    }
    if (low.contains('бабочк') && !low.contains('сит-ап')) {
      return 'assets/exercises/yoga_butterfly.webp';
    }
    if (low.contains('сфинкс')) {
      return 'assets/exercises/yoga_sphinx.webp';
    }
    if (low.contains('кобр') || low.contains('собака мордой вверх')) {
      return 'assets/exercises/yoga_cobra_updog.webp';
    }
    if (low.contains('собака мордой вниз')) {
      return 'assets/exercises/yoga_down_dog.webp';
    }
    if (low.contains('поза ребёнк') || low.contains('баласан') || low.contains('поза щенк')) {
      return 'assets/exercises/yoga_child_puppy.webp';
    }
    if (low.contains('голуб')) {
      return 'assets/exercises/yoga_pigeon.webp';
    }
    if (low.contains('кошка-корова')) {
      return 'assets/exercises/yoga_cat_cow.webp';
    }
    if (low.contains('воина iii') || low.contains('полумесяц') || low.contains('ласточк') || low.contains('наклон на одной ноге')) {
      return 'assets/exercises/yoga_warrior3.webp';
    }
    if (low.contains('воина ii') || low.contains('обратный воин')) {
      return 'assets/exercises/yoga_warrior2.webp';
    }
    if (low.contains('воина i') || low.contains('поза воина') || low.contains('сурья намаскар')) {
      return 'assets/exercises/yoga_warrior1.webp';
    }
    if (low.contains('поза дерева') || low.contains('поза орла') || low.contains('поза танцора')) {
      return 'assets/exercises/yoga_tree.webp';
    }
    if (low.contains('поза треугольника') || low.contains('бокового угла')) {
      return 'assets/exercises/yoga_triangle.webp';
    }
    if (low.contains('поза ворон')) {
      return 'assets/exercises/yoga_chair_crow.webp';
    }
    if (low.contains('поза стула') || low.contains('поза горы')) {
      return 'assets/exercises/func_squat_overhead.webp';
    }
    if (low.contains('верблюд') || low.contains('поза моста') || low.contains('поза лука')) {
      return 'assets/exercises/yoga_camel_wheel.webp';
    }
    if (low.contains('поза полумоста') || low.contains('сету бандхасан')) {
      return 'assets/exercises/glute_bridge.webp';
    }
    if (low.contains('поза лодки') || low.contains('лодочка на спине') || low.contains('покачивания в лодочке') || low.contains('hollow')) {
      return 'assets/exercises/yoga_boat_hollow.webp';
    }
    if (low.contains('берёзк') || low.contains('ноги вверх у стены') || low.contains('шавасан') || low.contains('дыхан') || low.contains('нади шодх') || low.contains('вакуум')) {
      return 'assets/exercises/yoga_legs_up_lotus.webp';
    }
    if (low.contains('маласан')) {
      return 'assets/exercises/strch_malasana.webp';
    }
    if (low.contains('90/90')) {
      return 'assets/exercises/strch_hips_9090.webp';
    }
    if (low.contains('колени к груди') || low.contains('счастливого ребёнк')) {
      return 'assets/exercises/strch_knees_chest.webp';
    }
    if (low.contains('книжка» лёжа') || low.contains('грудного отдела «книжка') || low.contains('скорпион')) {
      return 'assets/exercises/strch_book_open.webp';
    }
    if (low.contains('широко разведённ') || low.contains('поперечный шпагат')) {
      return 'assets/exercises/strch_pancake.webp';
    }
    if (low.contains('шпагат') || low.contains('полушпагат')) {
      return 'assets/exercises/yoga_splits.webp';
    }
    if (low.contains('наклон вперёд') || low.contains('уттанасан')) {
      return 'assets/exercises/yoga_forward_fold.webp';
    }
    if (low.contains('наклон к прямым ногам сидя') || low.contains('наклон к одной ноге сидя') || low.contains('скручивание сидя') || low.contains('йога с блоками')) {
      return 'assets/exercises/strch_spine_seated.webp';
    }
    if (low.contains('вытяжение шеи') || (low.contains('растяжка') && low.contains('шеи'))) {
      return 'assets/exercises/strch_neck.webp';
    }
    if (low.contains('растяжка предплеч') || low.contains('кистей') || low.contains('изометрика хвата')) {
      return 'assets/exercises/strch_wrist.webp';
    }
    if (low.contains('мобилити голеностоп')) {
      return 'assets/exercises/strch_ankle.webp';
    }
    if (low.contains('вращения плеч') || low.contains('суставная разминка') || low.contains('боковые наклоны стоя') || low.contains('круги тазом')) {
      return 'assets/exercises/strch_shoulder_circles.webp';
    }
    if (low.contains('растяжка трицепса') || low.contains('замок рук за спин')) {
      return 'assets/exercises/strch_tricep.webp';
    }
    if ((low.contains('растяжка грудных') ||
            low.contains('растяжка плеч') ||
            low.contains('раскрытие груди') ||
            low.contains('раскрытие грудного отдела и круги') ||
            low.contains('сведение лопаток')) &&
        !low.contains('лёжа') &&
        !low.contains('книжка')) {
      return 'assets/exercises/strch_chest.webp';
    }
    if (low.contains('растяжка икр')) {
      return 'assets/exercises/strch_calf.webp';
    }
    if (low.contains('растяжка задней поверхности бедра') || (low.contains('заминка') && low.contains('ног'))) {
      return 'assets/exercises/strch_hamstring.webp';
    }
    if (low.contains('растяжка квадрицепса')) {
      return 'assets/exercises/strch_quad.webp';
    }
    if ((low.contains('растяжка ягодиц') || low.contains('четвёрка')) && !low.contains('голуб')) {
      return 'assets/exercises/strch_glute.webp';
    }
    if (low.contains('сгибателей бедра в низком выпаде') || low.contains('лучшая растяжка') || low.contains('заминка')) {
      return 'assets/exercises/strch_world_lunge.webp';
    }
    if (low.contains('скручивание лёжа')) {
      return 'assets/exercises/abs_spine_twist.webp';
    }
    if (low.contains('боковая планка')) {
      return 'assets/exercises/abs_side_plank.webp';
    }
    if (low.contains('чатуранга')) {
      return 'assets/exercises/str_pushup.webp';
    }

    // === 2. ДЗЮДО (11 студийных 2-атлетных GIF в синем/белом кимоно на татами!) ===
    if (low.contains('индийские отжимания') ||
        low.contains('нырки-отжимания') ||
        low.contains('проныриванием') ||
        low.contains('хинду')) {
      return 'assets/exercises/str_pushup_hindu.webp';
    }
    if (low.contains('о-госи') || low.contains('коси-гурума') || low.contains('броска через бедро')) {
      return 'assets/exercises/judo_ogoshi.webp';
    }
    if (low.contains('сэой-нагэ') || low.contains('содэ-цурикоми') || low.contains('броска через спину')) {
      return 'assets/exercises/judo_seoi_nage.webp';
    }
    if (low.contains('о-сото-гари')) {
      return 'assets/exercises/judo_osoto_gari.webp';
    }
    if (low.contains('о-учи-гари') || low.contains('ко-учи-гари')) {
      return 'assets/exercises/judo_ouchi_gari.webp';
    }
    if (low.contains('учи-мата') || low.contains('харай-госи')) {
      return 'assets/exercises/judo_uchi_mata.webp';
    }
    if (low.contains('тай-отоси') || low.contains('дэ-аси-барай')) {
      return 'assets/exercises/judo_tai_otoshi.webp';
    }
    if (low.contains('томоэ-нагэ') || low.contains('суми-гаэси')) {
      return 'assets/exercises/judo_sac_throw.webp';
    }
    if (low.contains('укэми') || low.contains('страховка')) {
      return 'assets/exercises/judo_ukemi.webp';
    }
    if (low.contains('рычаг локтя') || low.contains('треугольник санкаку')) {
      return 'assets/exercises/judo_armbar_triangle.webp';
    }
    if (low.contains('креветк') || low.contains('переходы по удержаниям') || low.contains('уход мостом') || low.contains('нэ-вадза')) {
      return 'assets/exercises/judo_shrimp_newaza.webp';
    }
    if (low.contains('сидзэн-тай') || low.contains('цуги-аси') || low.contains('аюми-аси') || low.contains('тай-сабаки') || low.contains('кудзуси')) {
      return 'assets/exercises/judo_stance_footwork.webp';
    }
    if (low.contains('ката-гурума') || low.contains('манекена (чучела)')) {
      return 'assets/exercises/judo_seoi_nage.webp';
    }

    // === 3. ВОЛЬНАЯ БОРЬБА (12 студийных GIF в синем/красном трико на ковре!) ===
    if (low.contains('укрепление шеи')) {
      return 'assets/exercises/wrest_neck_iso.webp';
    }
    if (low.contains('подъём по канату') || low.contains('лазание по канату')) {
      return 'assets/exercises/wrest_rope_climb.webp';
    }
    if (low.contains('толкание саней') || low.contains('sled push')) {
      return 'assets/exercises/wrest_sled_push.webp';
    }
    if (low.contains('проход в пятку') || low.contains('ankle pick')) {
      return 'assets/exercises/wrest_ankle_pick.webp';
    }
    if (low.contains('проход в две ноги') || low.contains('double leg')) {
      return 'assets/exercises/wrest_double_leg.webp';
    }
    if (low.contains('проход в одну ногу') || low.contains('single leg') || low.contains('проход у клетки')) {
      return 'assets/exercises/wrest_single_leg.webp';
    }
    if (low.contains('спрол')) {
      return 'assets/exercises/wrest_sprawl.webp';
    }
    if (low.contains('заход за руку') || low.contains('поднырив') || low.contains('швунг') || low.contains('срыв захват') || low.contains('тяга резины: проход') || low.contains('тяга жгута')) {
      return 'assets/exercises/wrest_arm_drag.webp';
    }
    if (low.contains('борцовский мост') || low.contains('борцовском мосту') || low.contains('на мосту')) {
      return 'assets/exercises/wrest_bridge.webp';
    }
    if (low.contains('суплекс') || low.contains('прогибом') || low.contains('мельниц')) {
      return 'assets/exercises/wrest_suplex_throw.webp';
    }
    if (low.contains('борцовская стойка') || low.contains('смена уровня')) {
      return 'assets/exercises/wrest_stance_level.webp';
    }
    if (low.contains('вставание из партера') || low.contains('ситуаут') || low.contains('гранби') || low.contains('накат') || low.contains('защита в партере')) {
      return 'assets/exercises/wrest_standup_sitout.webp';
    }

    // === 4. БОКС И ММА (13 студийных GIF с перчатками и спарринг-партнёром!) ===
    if (low.contains('канаты') || low.contains('battle ropes')) {
      return 'assets/exercises/mma_battle_ropes.webp';
    }
    if (low.contains('кувалд')) {
      return 'assets/exercises/mma_sledgehammer.webp';
    }
    if (low.contains('медицинбол') && low.contains('груди')) {
      return 'assets/exercises/box_medball_chest.webp';
    }
    if (low.contains('граунд-энд-паунд')) {
      return 'assets/exercises/mma_ground_pound.webp';
    }
    if (low.contains('гильотин') || low.contains('удушение') || low.contains('кимур')) {
      return 'assets/exercises/mma_choke_kimura.webp';
    }
    if (low.contains('фронт-кик') || low.contains('сайд-кик') || (low.contains('присед') && low.contains('удар ногой'))) {
      return 'assets/exercises/mma_front_side_kick.webp';
    }
    if (low.contains('кик') || low.contains('чек голен') || low.contains('махи ногами mma')) {
      return 'assets/exercises/mma_round_kick.webp';
    }
    if ((low.contains('колен') && (low.contains('клинч') || low.contains('удар коленом') || low.contains('у сетки'))) ||
        low.contains('локтем') ||
        low.contains('бэк-фист') ||
        low.contains('супермен-панч')) {
      return 'assets/exercises/mma_clinch_knee_elbow.webp';
    }
    if (low.contains('тяжёлом мешке') || low.contains('пневматическая груша')) {
      return 'assets/exercises/box_heavy_bag.webp';
    }
    if (low.contains('уклон') || low.contains('нырки под') || low.contains('оттяжк') || low.contains('подставка плеч') || low.contains('сбив джеба') || low.contains('груша на растяжках')) {
      return 'assets/exercises/box_defense_slip.webp';
    }
    if (low.contains('апперкот') || low.contains('печени')) {
      return 'assets/exercises/box_uppercut.webp';
    }
    if (low.contains('хук')) {
      return 'assets/exercises/box_hook.webp';
    }
    if (low.contains('боевая стойка') || low.contains('стойка mma') || (low.contains('челнок') && !low.contains('спринт') && !low.contains('бег')) || low.contains('смещения') || low.contains('циркуль') || low.contains('удержание рук в защите')) {
      return 'assets/exercises/box_stance_footwork.webp';
    }
    if (low.contains('джеб') || low.contains('кросс') || low.contains('двойка') || low.contains('прямых ударов') || low.contains('прямой удар') || low.contains('бой с тень') || low.contains('серия') || low.contains('боксёрский кардио')) {
      return 'assets/exercises/box_jab_cross.webp';
    }

    // === 5. ПРЕСС И КОР ===
    if (low.contains('кросс-скалолаз') || low.contains('перекрёстным подтягиванием')) {
      return 'assets/exercises/fat_cross_climber.webp';
    }
    if (low.contains('скалолаз') || low.contains('альпинист') || low.contains('прыжки в планке') || low.contains('смена ног из упора')) {
      return 'assets/exercises/fat_mountain_climber.webp';
    }
    if (low.contains('велосипед')) {
      return 'assets/exercises/abs_bicycle.webp';
    }
    if (low.contains('мёртвый жук') || low.contains('dead bug')) {
      return 'assets/exercises/abs_dead_bug.webp';
    }
    if (low.contains('касание пяток')) {
      return 'assets/exercises/abs_heel_touchers.webp';
    }
    if (low.contains('русские скручиван')) {
      return 'assets/exercises/abs_russian_twist.webp';
    }
    if (low.contains('молитва') || (low.contains('скручиван') && low.contains('блоке'))) {
      return 'assets/exercises/abs_cable_crunch.webp';
    }
    if (low.contains('подъём ног в висе') || low.contains('к перекладине') || low.contains('toes-to-bar')) {
      return 'assets/exercises/abs_hanging_leg_raise.webp';
    }
    if (low.contains('складка v-up') || low.contains('v-складк')) {
      return 'assets/exercises/abs_v_up.webp';
    }
    if (low.contains('ножниц')) {
      return 'assets/exercises/abs_flutter_scissors.webp';
    }
    if (low.contains('подъём прямых ног') || low.contains('подъём ног лёжа')) {
      return 'assets/exercises/abs_leg_raise.webp';
    }
    if (low.contains('обратные скручиван')) {
      return 'assets/exercises/abs_reverse_crunch.webp';
    }
    if (low.contains('сит-апы «бабочка')) {
      return 'assets/exercises/abs_frog_situp.webp';
    }
    if (low.contains('сит-ап') || low.contains('подъём корпуса на пресс')) {
      return 'assets/exercises/abs_situp.webp';
    }
    if (low.contains('косые скручиван') || (low.contains('скручиван') && low.contains('косые'))) {
      return 'assets/exercises/abs_oblique_crunch.webp';
    }
    if (low.contains('уголок') || low.contains('l-sit')) {
      return 'assets/exercises/str_l_sit.webp';
    }
    if (low.contains('обратная планка')) {
      return 'assets/exercises/func_reverse_plank.webp';
    }
    if (low.contains('пила') || low.contains('body saw')) {
      return 'assets/exercises/func_body_saw.webp';
    }
    if (low.contains('планка с касанием плеч')) {
      return 'assets/exercises/abs_plank_shoulder_tap.webp';
    }
    if (low.contains('птица-собака') || low.contains('bird-dog') || low.contains('вытягиванием руки и ноги')) {
      return 'assets/exercises/func_bird_dog.webp';
    }
    if (low.contains('планка') && !low.contains('т-планк') && !low.contains('перекаты')) {
      return 'assets/exercises/abs_plank.webp';
    }
    if (low.contains('инчворм') || low.contains('червячок')) {
      return 'assets/exercises/abs_inchworm.webp';
    }
    if (low.contains('краб')) {
      return 'assets/exercises/func_crab_toe_touch.webp';
    }
    if (low.contains('скручиван') && !low.contains('выпад') && !low.contains('дровосек')) {
      return 'assets/exercises/abs_crunch.webp';
    }

    // === 6. ЖИРОСЖИГАНИЕ И КАРДИО / HIIT ===
    if (low.contains('гребн') || low.contains('concept2')) {
      return 'assets/exercises/cardio_rowing.webp';
    }
    if (low.contains('запрыгивания на тумбу') || low.contains('box jump')) {
      return 'assets/exercises/cf_box_jump.webp';
    }
    if (low.contains('подтягиванием коленей') || low.contains('tuck jump')) {
      return 'assets/exercises/fat_tuck_jump.webp';
    }
    if (low.contains('беговая дорожка')) {
      return 'assets/exercises/fat_treadmill_incline.webp';
    }
    if (low.contains('лыжник')) {
      return 'assets/exercises/fat_ski_hops.webp';
    }
    if (low.contains('перекрёстные прыжки') || low.contains('criss-cross')) {
      return 'assets/exercises/fat_crisscross_jacks.webp';
    }
    if (low.contains('через линию') || low.contains('касанием пола') || low.contains('touchdown') || low.contains('челночный бег') || low.contains('челнок-спринт')) {
      return 'assets/exercises/fat_line_hops.webp';
    }
    if (low.contains('дьявольский жим') || low.contains('devil press')) {
      return 'assets/exercises/cf_devil_press.webp';
    }
    if (low.contains('бёрпи') || low.contains('берпи') || low.contains('перекаты из приседа в планку')) {
      return 'assets/exercises/fat_burpee.webp';
    }
    if (low.contains('джампинг-джек') || low.contains('jumping jack') || low.contains('приставные шаги с хлопком')) {
      return 'assets/exercises/fat_jumping_jacks.webp';
    }
    if (low.contains('звезда') && low.contains('прыж')) {
      return 'assets/exercises/fat_star_jump.webp';
    }
    if (low.contains('конькобеж') || low.contains('хайсман')) {
      return 'assets/exercises/fat_skater_hops.webp';
    }
    if (low.contains('медвеж') || low.contains('походка крокодила')) {
      return 'assets/exercises/fat_bear_crawl.webp';
    }
    if (low.contains('скакалк')) {
      return 'assets/exercises/fat_jump_rope.webp';
    }
    if (low.contains('airbike') || low.contains('велотренаж')) {
      return 'assets/exercises/fat_air_bike.webp';
    }
    if (low.contains('бег') || low.contains('высоким подниманием') || low.contains('высоким коленом') || low.contains('быстрые ноги') || low.contains('марш') || low.contains('ходьба') || low.contains('табата')) {
      return 'assets/exercises/fat_high_knees.webp';
    }
    if (low.contains('прыжковые выпады')) {
      return 'assets/exercises/fat_jump_lunge.webp';
    }
    if (low.contains('выпрыгиван') || low.contains('jump squat') || low.contains('прыжковые присед') || low.contains('прыжки с разворотом') || low.contains('прыжки в сумо') || low.contains('прыжки на одной ноге')) {
      return 'assets/exercises/fat_jump_squat.webp';
    }

    // === 7. ЯГОДИЦЫ И НОГИ ===
    if (low.contains('hip thrust') || (low.contains('ягодичный мост') && low.contains('штангой'))) {
      return 'assets/exercises/glute_hip_thrust_barbell.webp';
    }
    if (low.contains('ягодичный мостик на одной ноге')) {
      return 'assets/exercises/glute_bridge_single.webp';
    }
    if (low.contains('мостик с шагами') || low.contains('bridge march') || low.contains('сгибание ног лёжа')) {
      return 'assets/exercises/func_bridge_march.webp';
    }
    if (low.contains('ягодичный мост')) {
      return 'assets/exercises/glute_bridge.webp';
    }
    if (low.contains('пожарный гидрант') || low.contains('махи ногой назад') || low.contains('отведение ноги')) {
      return 'assets/exercises/glute_side_abduction.webp';
    }
    if (low.contains('стульчик у стены') || low.contains('wall sit')) {
      return 'assets/exercises/cf_wall_sit.webp';
    }
    if (low.contains('сисси')) {
      return 'assets/exercises/str_sissy_squat.webp';
    }
    if (low.contains('monster walk') || low.contains('шаги в полуприседе')) {
      return 'assets/exercises/func_monster_walk.webp';
    }
    if (low.contains('пистолет') || low.contains('на одной ноге к стулу') || low.contains('баланса на одной ноге')) {
      return 'assets/exercises/glute_pistol_squat.webp';
    }
    if (low.contains('болгарск') || low.contains('сплит-присед')) {
      return 'assets/exercises/glute_split_squat.webp';
    }
    if (low.contains('гоблет')) {
      return 'assets/exercises/glute_goblet_squat.webp';
    }
    if (low.contains('плие') || low.contains('сумо')) {
      return 'assets/exercises/glute_sumo_squat.webp';
    }
    if (low.contains('приседания со штангой')) {
      return 'assets/exercises/str_barbell_squat.webp';
    }
    if (low.contains('трастер') || low.contains('wall ball') || low.contains('броски мяча в стену')) {
      return 'assets/exercises/str_thruster.webp';
    }
    if (low.contains('присед + жим рук вверх') || low.contains('overhead reach')) {
      return 'assets/exercises/func_squat_overhead.webp';
    }
    if (low.contains('присед')) {
      return 'assets/exercises/glute_air_squat.webp';
    }
    if (low.contains('реверанс') || low.contains('curtsy')) {
      return 'assets/exercises/func_curtsy_lunge.webp';
    }
    if (low.contains('выпад') && (low.contains('скручиван') || low.contains('разворотом'))) {
      return 'assets/exercises/func_lunge_twist.webp';
    }
    if (low.contains('боковой выпад')) {
      return 'assets/exercises/glute_lateral_lunge.webp';
    }
    if (low.contains('выпады назад')) {
      return 'assets/exercises/glute_reverse_lunge.webp';
    }
    if (low.contains('выпад')) {
      return 'assets/exercises/glute_walking_lunge.webp';
    }
    if (low.contains('зашагиван')) {
      return 'assets/exercises/glute_step_up.webp';
    }
    if (low.contains('подъём на носки') || low.contains('подъёмы на носки')) {
      return 'assets/exercises/glute_calf_raise.webp';
    }

    // === 8. СИЛОВЫЕ, РУКИ, СПИНА, КРОССФИТ ===
    if (low.contains('стойке на руках') || low.contains('hspu')) {
      return 'assets/exercises/str_pushup_hspu.webp';
    }
    if (low.contains('щукой') || low.contains('уголком')) {
      return 'assets/exercises/str_pushup_pike.webp';
    }
    if (low.contains('лучник') || low.contains('archer')) {
      return 'assets/exercises/str_archer_pushup.webp';
    }
    if (low.contains('на возвышении') || low.contains('decline')) {
      return 'assets/exercises/str_decline_pushup.webp';
    }
    if (low.contains('лопаточные')) {
      return 'assets/exercises/str_scapula_pushup.webp';
    }
    if (low.contains('человека-паука') || low.contains('spiderman')) {
      return 'assets/exercises/func_spiderman_pushup.webp';
    }
    if (low.contains('т-планк')) {
      return 'assets/exercises/func_pushup_tplank.webp';
    }
    if (low.contains('алмазные отжимания')) {
      return 'assets/exercises/str_pushup_diamond.webp';
    }
    if (low.contains('широкие отжимания')) {
      return 'assets/exercises/str_pushup_wide.webp';
    }
    if (low.contains('отжим') && (low.contains('хлопком') || low.contains('взрывные'))) {
      return 'assets/exercises/str_pushup_clap.webp';
    }
    if (low.contains('обратные отжимания')) {
      return 'assets/exercises/str_bench_dip.webp';
    }
    if (low.contains('отжимания на брусьях')) {
      return 'assets/exercises/str_parallel_dip.webp';
    }
    if (low.contains('с колен') && low.contains('отжим')) {
      return 'assets/exercises/str_pushup_knee.webp';
    }
    if (low.contains('отжим')) {
      return 'assets/exercises/str_pushup.webp';
    }
    if (low.contains('жим штанги лёжа') || low.contains('жим от груди')) {
      return 'assets/exercises/str_barbell_bench.webp';
    }
    if (low.contains('жим гантелей') || low.contains('вращение блина') || low.contains('удары руками вверх')) {
      return 'assets/exercises/str_shoulder_press.webp';
    }
    if (low.contains('взятие на грудь') || low.contains('clean')) {
      return 'assets/exercises/cf_dumbbell_clean.webp';
    }
    if (low.contains('рывок гантели') || low.contains('snatch')) {
      return 'assets/exercises/cf_dumbbell_snatch.webp';
    }
    if (low.contains('румынск')) {
      return 'assets/exercises/glute_romanian_deadlift.webp';
    }
    if (low.contains('становая') && low.contains('гантел')) {
      return 'assets/exercises/str_dumbbell_deadlift.webp';
    }
    if (low.contains('становая')) {
      return 'assets/exercises/str_barbell_deadlift.webp';
    }
    if (low.contains('верхнего блока')) {
      return 'assets/exercises/str_lat_pulldown.webp';
    }
    if (low.contains('австралийские подтягивания')) {
      return 'assets/exercises/str_inverted_row.webp';
    }
    if (low.contains('trx')) {
      return 'assets/exercises/func_trx_row.webp';
    }
    if (low.contains('подтягивания')) {
      return 'assets/exercises/str_pullup.webp';
    }
    if (low.contains('тяга штанги')) {
      return 'assets/exercises/str_barbell_row.webp';
    }
    if (low.contains('тяга гантелей') || low.contains('тяга в наклоне') || low.contains('тяга полотенца') || low.contains('тяга гири')) {
      return 'assets/exercises/str_dumbbell_row.webp';
    }
    if (low.contains('бицепс')) {
      return 'assets/exercises/str_bicep_curl.webp';
    }
    if (low.contains('махи гирей') || low.contains('дровосек')) {
      return 'assets/exercises/str_kettlebell_swing.webp';
    }
    if (low.contains('прогулка фермера')) {
      return 'assets/exercises/str_farmers_walk.webp';
    }
    if (low.contains('медбол')) {
      return 'assets/exercises/str_medball_slam.webp';
    }
    if (low.contains('турецкий подъём')) {
      return 'assets/exercises/str_turkish_getup.webp';
    }
    if (low.contains('гиперэкстенз')) {
      return 'assets/exercises/str_back_extension.webp';
    }
    if (low.contains('лодочк') || low.contains('супермен') || low.contains('пловец') || low.contains('арка на животе') || low.contains('саранч')) {
      return 'assets/exercises/str_swimmer_back.webp';
    }

    return null;
  }

  /// Точная, подробная и понятная новичку инструкция, строго синхронизированная с 3D-анимацией
  static ExerciseGuide forExercise(ExerciseItem ex, {String sport = 'Функционал'}) {
    final choreo = Exercise3DChoreography.resolve(ex, sport);
    final gif = verifiedGifFor(ex);

    switch (choreo.motion) {
      case Motion3DType.boxingStance:
        return ExerciseGuide(
          startPosition:
              'Встань в боевую стойку: ноги на ширине плеч, передняя нога (левая для правши) на полшага впереди, задняя пятка слегка приподнята. Корпус развёрнут полубоком (~45°).',
          steps: const [
            'Подними оба кулака к скулам/подбородку, локти плотно прижаты к рёбрам (защищают корпус).',
            'Слегка согни колени — центр тяжести ровно между двумя ногами (50/50), вес перенесён на переднюю часть стоп (на носки).',
            'Выполняй мягкое пружинистое покачивание на носках, не ставя заднюю пятку на пол.',
            'Подбородок опущен к груди, взгляд направлен вперёд «из-под бровей» — держи баланс и собранность весь подход.',
          ],
          breathing: 'Ровное спокойное дыхание носом — плечи расслаблены, не зажимай шею.',
          commonMistake:
              'Стопы стоят на одной прямой линии (теряется равновесие), прямые ноги или опущенные вниз руки.',
          easierTip:
              'Сначала просто держи правильную стойку и плавно переноси вес с передней ноги на заднюю без прыжков.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.boxingFootwork:
        return ExerciseGuide(
          startPosition:
              'Боевая стойка боксёра: кулаки у подбородка, колени мягкие, вес на подушечках стоп.',
          steps: const [
            'Для шага вперёд сначала шагает передняя нога, задняя мгновенно подтягивается на то же расстояние.',
            'Для шага назад первой идёт задняя нога, передняя скользит следом — ширина стойки не меняется!',
            'При смещении в сторону (сайд-степ) первой двигается ближайшая к направлению нога.',
            'Держи руки у подбородка и не подпрыгивай высоко — перемещение стелется низко над полом.',
          ],
          breathing: 'Ритмичное ровное дыхание в такт шагам.',
          commonMistake:
              'Скрещивание ног при шаге (моментальная потеря баланса) и опускание защиты.',
          easierTip:
              'Уменьши темп и делай чёткие короткие приставные шаги по 15–20 см.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.boxingJabCross:
        return ExerciseGuide(
          startPosition:
              'Боевая стойка: вес на носках, левый кулак чуть впереди на уровне глаз, правый плотно прижат к подбородку.',
          steps: const [
            'Левый Джеб: резко выброси переднюю руку строго по прямой, довернув кулак в конце и прикрыв плечом подбородок.',
            'Мгновенно верни левую руку по той же прямой обратно в защиту.',
            'Правый Кросс: разверни заднюю пятку наружу, вкрути бедро и плечо — рука вылетает по прямой линии в цель.',
            'Во время каждого удара вторая рука ОБЯЗАТЕЛЬНО остаётся у челюсти.',
          ],
          breathing: 'Короткий резкий выдох («тсс!» / «ха!») точно в момент каждого удара.',
          commonMistake:
              'Замах рукой назад перед ударом и опущенная вторая рука.',
          easierTip:
              'Отрабатывай удары плавно перед зеркалом в 60% скорости, следя за возвратом рук.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.boxingHooksUppercuts:
        return ExerciseGuide(
          startPosition:
              'Боевая стойка, локти прижаты к корпусу, колени заряжены для вращения корпуса.',
          steps: const [
            'Боковой Хук: согни руку под 90° параллельно полу, удар идёт за счёт резкого разворота ноги и таза, а не одной рукой.',
            'Апперкот: слегка подсядь на ногах и выброси короткий удар снизу вверх за счёт толчка ногами.',
            'Не размахивай широко — локти движутся по короткой, плотной дуге.',
            'После серии сразу возвращай оба кулака к подбородку и делай шаг в сторону.',
          ],
          breathing: 'Серия коротких выдохов на каждый удар («тсс-тсс-ха!»).',
          commonMistake:
              'Широкие «колхозные» замахи с прямой рукой и завал корпуса вперёд.',
          easierTip:
              'Делай медленную двойку «Хук → пауза → Апперкот», чувствуя разворот таза.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.boxingDefense:
        return ExerciseGuide(
          startPosition:
              'Собранная боевая стойка, руки плотно у скул, взгляд строго на воображаемого соперника.',
          steps: const [
            'Уклон: перенеси вес на одну ногу и смести голову с линии атаки за счёт сгибания ног и поворота плеча (не просто гни поясницу!).',
            'Нырок: подсядь на коленях и прорисуй головой букву «U» под воображаемым боковым ударом.',
            'Держи взгляд направленным вперёд — никогда не опускай глаза в пол!',
            'Из нижней точки уклона/нырка пружинисто выходи обратно в стойку, готовый к контратаке.',
          ],
          breathing: 'Короткий выдох на уклоне/нырке, вдох при возврате в стойку.',
          commonMistake:
              'Наклон прямой спиной вниз вместо работы ногами и потеря зрительного контроля.',
          easierTip:
              'Выполняй плавные уклоны влево-вправо в комфортной амплитуде, держа руки у лица.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.mmaFrontKick:
        return ExerciseGuide(
          startPosition:
              'Стойка MMA: стопы чуть шире и фронтальнее, чем в боксе, кулаки у головы, корпус собран.',
          steps: const [
            'Сначала высоко подними согнутое колено ударной ноги прямо к груди (замах).',
            'Мощным толчком таза вперёд выпрями ногу, нанося удар подушечкой стопы (пальцы натянуты на себя!).',
            'Опорная нога слегка мягкая, корпус чуть отклонён назад для баланса и длины удара.',
            'Быстро верни колено обратно и мягко поставь ногу в стойку.',
          ],
          breathing: 'Резкий выдох в момент выпрямления ноги.',
          commonMistake:
              'Мах прямой ногой снизу вместо чёткого выноса колена и «упавшие» вниз руки.',
          easierTip:
              'Бей на уровне пояса и держись одной рукой за стену для отработки баланса.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.mmaKick:
        return ExerciseGuide(
          startPosition:
              'Стойка MMA, вес распределён равномерно, руки защищают подбородок.',
          steps: const [
            'Сделай небольшой шаг опорной ногой в сторону и разверни её пяткой к цели (это открывает таз!).',
            'Вынеси ударную ногу по дуге, поворачивая бедро строго горизонтально.',
            'Одноимённая рука делает лёгкий отмах для баланса, вторая рука строго прикрывает челюсть.',
            'Сразу сложи ногу обратно и вернись в устойчивую стойку.',
          ],
          breathing: 'Хлёсткий выдох на пике удара.',
          commonMistake:
              'Отсутствие разворота опорной стопы (перегружает колено и лишает удар силы).',
          easierTip:
              'Начинай с низких лоу-киков на уровне колена/бедра, постепенно поднимая высоту.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.mmaKneeElbow:
        return ExerciseGuide(
          startPosition:
              'Плотная боевая стойка, руки готовы к контролю клинча или короткому удару локтем.',
          steps: const [
            'При ударе коленом: представь захват за шею соперника, потяни руки вниз к бедру и одновременно выстрели тазом и коленом вперёд-вверх.',
            'При ударе локтем: проверни бедро и плечо, ведя острый локоть строго горизонтально, вторая рука у головы.',
            'Носок ударной ноги натянут вниз, опорная пятка слегка поднимается.',
            'Чётко вернись в защитную стойку без потери равновесия.',
          ],
          breathing: 'Короткий мощный выдох на каждом ударе коленом/локтем.',
          commonMistake:
              'Подъём колена просто вверх без подачи таза вперёд.',
          easierTip:
              'Выполняй в спокойном темпе, фиксируя баланс на опорной ноге на 1 секунду.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.mmaSprawl:
        return ExerciseGuide(
          startPosition:
              'Низкая защитная стойка MMA/борьбы, колени согнуты, руки перед собой.',
          steps: const [
            'Мгновенно поставь ладони на пол и отбрось обе ноги далеко назад и слегка в стороны.',
            'Прижми бёдра и таз к полу (представь, что давишь весом на плечи атакующего соперника).',
            'Грудь и голова при этом ПОДНЯТЫ вверх — взгляд вперёд, спина в прогибе!',
            'Мощным толчком рук подтяни ноги под себя и взрывом поднимись обратно в стойку.',
          ],
          breathing: 'Резкий выдох при сбросе ног, вдох при подъёме в стойку.',
          commonMistake:
              'Опускание головы вниз и слабый «мягкий» сброс без опоры на руки.',
          easierTip:
              'Отшагивай ногами назад поочерёдно вместо резкого прыжка.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.wrestlingAnklePick:
        return ExerciseGuide(
          startPosition:
              'Низкая борцовская стойка напротив партнёра: левой рукой возьми плотный захват за шею (Collar Tie), правая рука готова к захвату пятки.',
          steps: const [
            'Загрузи переднюю ногу партнёра: резко дёрни его шею вниз и чуть в сторону, чтобы его вес «прилип» к передней стопе.',
            'Мгновенно сделай смену уровня (сядь глубоко ногами, спина ровная) — не наклоняйся с прямыми ногами!',
            'Свободной рукой обхвати ПЯТКУ загруженной ноги партнёра сзади, фиксируя её к ковру/на себя.',
            'Одновременно плечом и рукой на шее толкни корпус партнёра диагонально назад прямо через его захваченную пятку — и переведи на ковёр!',
          ],
          breathing: 'Короткий взрывной выдох в момент срыва вниз и подхвата пятки.',
          commonMistake:
              'Попытка тянуться к пятке с прямыми ногами без загрузки шеи (партнёр легко отшагнёт ногой назад).',
          easierTip:
              'Сначала медленно отработай связку «1 — срыв шеи, 2 — касание пятки, 3 — толчок плечом» в режиме 0.6x.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.wrestlingDoubleLeg:
        return ExerciseGuide(
          startPosition:
              'Низкая борцовская стойка, стопы шире плеч, локти прижаты к корпусу, голова поднята — смотри в грудь партнёра.',
          steps: const [
            'Смена уровня: резко согни колени ниже пояса партнёра, сохраняя спину прямой.',
            'Проходной шаг (Penetration Step): выстрели передней ногой глубоко между ног партнёра и мягко опустись на переднее колено.',
            'Голова строго СНАРУЖИ бедра партнёра (не опускай подбородок в пол — иначе попадёшь на гильотину!), обе руки плотно сцеплены под коленями.',
            'Взрывом выпрями заднюю ногу, толкни плечом в живот и сбей партнёра диагонально в сторону, где находится твоя голова!',
          ],
          breathing: 'Взрывной выдох на выстреле и выносе партнёра.',
          commonMistake:
              'Опущенная голова, сгорбленная спина и проход без глубокого шага между ног.',
          easierTip:
              'Отрабатывай чёткую смену уровня + проходной шаг в медленном темпе с контролем положения головы.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.wrestlingSingleLeg:
        return ExerciseGuide(
          startPosition:
              'Борцовская стойка со смещением угла к передней ноге партнёра, корпус собран, взгляд вперёд.',
          steps: const [
            'Опусти уровень ногами и сделай быстрый шаг снаружи/внутрь к ОДНОЙ передней ноге партнёра.',
            'Прижми голову плотно ВНУТРИ к груди/рёбрам партнёра (ухо к груди — спина прямая!).',
            'Обхвати ногу обеими руками и зажми её плотно между своих бёдер, одновременно поднимаясь вверх до уровня пояса.',
            'Поверни корпус по дуге, лишая партнёра опоры на второй ноге, и переведи на ковёр.',
          ],
          breathing: 'Выдох на входе и подъёме захваченной ноги.',
          commonMistake:
              'Голова опущена вниз и «отклеена» от груди партнёра — теряется рычаг.',
          easierTip:
              'Сфокусируйся на прямой спине и плотном прижатии плеча/головы к корпусу партнёра.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.wrestlingArmDragDuck:
        return ExerciseGuide(
          startPosition:
              'Стойка в плотном контакте с партнёром, контроль кисти/локтя (Hand Fighting).',
          steps: const [
            'Плотно захвати запястье и трицепс руки партнёра (или подними его локоть вверх для подныривания).',
            'Сделай резкую смену уровня ногами и проведи его руку мимо себя (или быстро поднырни головой прямо под его поднятый локоть!).',
            'Шагни глубоко за спину партнёра, не оставаясь перед ним.',
            'Сомкни плотный замок на талии за спиной и забери контроль!',
          ],
          breathing: 'Короткий резкий выдох на срыве руки и заходе за спину.',
          commonMistake:
              'Попытка тянуть партнёра силой рук без движения собственным корпусом и ногами.',
          easierTip:
              'Делай плавный шаг в сторону на каждом подрыве руки, отрабатывая траекторию захода за спину.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.judoFootSweep:
        return ExerciseGuide(
          startPosition:
              'Классический захват дзюдо за рукав и отворот напротив партнёра, стопы подвижны на татами.',
          steps: const [
            'Кудзуси: руками выведи вес партнёра точно на пятку/боковую стопу атакуемой ноги.',
            'Сделай плотный шаг опорной ногой рядом со стопой партнёра (грудь к груди!).',
            'Выполни резкую подсечку подошвой под пятку (Ко-учи / Дэ-аси) или мощный отхват ногой сзади (О-сото-гари).',
            'Доведи движение руками вниз, контролируя падение партнёра на татами.',
          ],
          breathing: 'Резкий выдох точно в момент касания стопы/отхвата.',
          commonMistake:
              'Подсечка без предварительного выведения партнёра из равновесия руками.',
          easierTip:
              'Сначала отрабатывай шаг опорной ноги и чёткое движение рук в режиме 0.6x.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.wrestlingStanceShot:
        return ExerciseGuide(
          startPosition:
              'Низкая борцовская стойка: стопы шире плеч, колени глубоко согнуты, спина ровная, локти прижаты к корпусу, голова поднята.',
          steps: const [
            'Смена уровня: опусти таз ещё ниже за счёт сгибания ног (спина не сгибается!).',
            'Сделай мощный проникающий шаг передней ногой далеко вперёд между ног воображаемого соперника.',
            'Плавно опустись на переднее колено с переносом импульса вперёд, руки «обхватывают» ноги цели.',
            'Толчком задней ноги выведи корпус вверх и вернись в базовую стойку.',
          ],
          breathing: 'Взрывной выдох на выстреле вперёд, спокойный вдох на возврате.',
          commonMistake:
              'Наклон спиной вниз с прямыми ногами и опущенный взгляд в пол.',
          easierTip:
              'Отрабатывай шаг без касания коленом пола — только смену уровня и шаг вперёд.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.judoUchikomi:
        return ExerciseGuide(
          startPosition:
              'Естественная стойка дзюдо Сидзэн-тай: стопы на ширине плеч, колени мягкие, руки держат воображаемый захват за отворот и рукав.',
          steps: const [
            'Кудзуси: сначала энергично потяни воображаемого соперника вверх и на себя (выведение на носки!).',
            'Цукури: сделай быстрый шаг и развернись на 180° спиной к цели, плотно подсев ниже центра тяжести.',
            'Держи спину прямой, а локти высоко — не «падай» грудью вперёд.',
            'Чётко вернись в исходную стойку с полным контролем баланса.',
          ],
          breathing: 'Выдох в момент резкой тяги руками и подворота.',
          commonMistake:
              'Разворот на прямых ногах без предварительной тяги руками (Кудзуси).',
          easierTip:
              'Раздели движение на два счёта: «1 — тяга и шаг», «2 — подворот и присед».',
          verifiedGifAsset: gif,
        );

      case Motion3DType.judoGroundShrimp:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на татами/коврик, колени согнуты, стопы стоят близко к тазу, локти защищают корпус.',
          steps: const [
            'Повернись на один бок, упираясь плечом и стопами в коврик.',
            'Мощным толчком стоп сдвинь таз далеко назад в сторону (тело сгибается как «креветка»).',
            'Освободив пространство, подтяни нижнее колено к груди для возврата защиты.',
            'Перекатись на спину и выполни движение в другую сторону.',
          ],
          breathing: 'Выдох при мощном выталкивании таза назад.',
          commonMistake:
              'Попытка двигаться лёжа плоско на спине вместо переката на бок/плечо.',
          easierTip:
              'Выполняй плавно, помогая себе руками отталкиваться от воображаемого соперника.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.wrestlingBridge:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на коврик, колени согнуты, стопы стоят широко и близко к ягодицам, ладони у плеч для страховки.',
          steps: const [
            'Сделай вдох и плавно подними таз высоко вверх за счёт ягодиц и ног.',
            'Перенеси часть веса на верх спины/затылок (или держи страховку на руках, если шея не подготовлена).',
            'Удерживай сильную дугу корпуса, равномерно давя всей стопой в пол.',
            'Подконтрольно, позвонок за позвонком, опустись обратно на коврик.',
          ],
          breathing: 'Спокойное ровное дыхание — не задерживай воздух на вершине моста.',
          commonMistake:
              'Резкий перенос всего веса на неразмятую шею без страховки руками.',
          easierTip:
              'Делай классический полумост (опора строго на лопатки и плечи, без нагрузки на шею!).',
          verifiedGifAsset: gif,
        );

      case Motion3DType.pushupStandard:
      case Motion3DType.divePushup:
        return ExerciseGuide(
          startPosition:
              'Упор лёжа: ладони чуть шире плеч под линией груди, тело вытянуто в прямую струну, пресс и ягодицы напряжены.',
          steps: const [
            'На вдохе плавно согни локти под углом ~45° назад (не разводи их строго в стороны).',
            'Опусти грудь почти до касания пола, не позволяя пояснице провисать.',
            'В нижней точке задержись на полсекунды, сохраняя контроль корпуса.',
            'На выдохе мощно выжми себя обратно в верхнюю точку.',
          ],
          breathing: 'Вдох — опускание вниз, сильный выдох — выжим вверх.',
          commonMistake:
              'Провисший таз, «упавшая» вниз голова и локти под 90° в стороны.',
          easierTip:
              'Поставь колени на коврик или упрись руками в край дивана/стены.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.pikeHandstandPushup:
        return ExerciseGuide(
          startPosition:
              'Встань в перевёрнутую букву «V» (как Собака мордой вниз): таз максимально высоко, руки чуть шире плеч.',
          steps: const [
            'Перенеси вес на руки и согни локти, направляя макушку головы чуть впереди линии ладоней (треугольником).',
            'Опустись до комфортной глубины, чувствуя мощную нагрузку в плечах.',
            'На выдохе выжми корпус обратно вверх, выталкивая плечи.',
            'Держи пресс напряжённым на протяжении всего подхода.',
          ],
          breathing: 'Вдох — опускание к полу, выдох — жим вверх.',
          commonMistake:
              'Опускание головы строго между ладонями вместо небольшого смещения вперёд.',
          easierTip:
              'Слегка согни колени и уменьши амплитуду опускания.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.dipsBenchBars:
        return ExerciseGuide(
          startPosition:
              'Упрись ладонями в край прочной скамьи/брусьев, плечи опущены вниз от ушей, спина близко к опоре.',
          steps: const [
            'На вдохе согни локти строго назад и опусти таз вертикально вниз.',
            'Остановись, когда плечи станут параллельны полу (угол в локтях ~90°).',
            'Не «проваливайся» глубоко вниз, чтобы не перегружать плечевые суставы.',
            'На выдохе разогни руки за счёт трицепсов до верха.',
          ],
          breathing: 'Вдох — вниз, выдох — выжим вверх.',
          commonMistake:
              'Отъезд тазом далеко от опоры и разведение локтей в стороны.',
          easierTip:
              'Согни ноги в коленях и поставь стопы ближе к себе — так нагрузка станет заметно легче.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.squatStandard:
      case Motion3DType.squatJump:
        return ExerciseGuide(
          startPosition:
              'Стопы чуть шире плеч, носки развёрнуты на 15–20° наружу, грудь раскрыта, спина прямая.',
          steps: const [
            'Начни движение с отведения таза назад, как будто садишься на стул позади тебя.',
            'Сгибай колени строго по направлению носков, пятки плотно прижаты к полу.',
            'Опустись до параллели бёдер с полом, не округляя поясницу.',
            'На выдохе оттолкнись пятками и выпрямись (в прыжковом варианте — мягко выпрыгни вверх и приземлись на согнутые колени).',
          ],
          breathing: 'Глубокий вдох — опускаемся вниз, выдох — мощный подъём вверх.',
          commonMistake:
              'Колени заваливаются внутрь и отрываются пятки от пола.',
          easierTip:
              'Приседай в половину амплитуды или до лёгкого касания стула сзади.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.pistolSingleLeg:
        return ExerciseGuide(
          startPosition:
              'Встань на одну опорную ногу, вторую вытяни вперёд (или отведи назад на опору), руки вытяни вперёд для противовеса.',
          steps: const [
            'Сфокусируй взгляд на одной неподвижной точке перед собой для баланса.',
            'Медленно отведи таз назад и согни опорное колено, держа пятку плотно на полу.',
            'Контролируй, чтобы колено не уходило внутрь.',
            'На выдохе плавно выпрями опорную ногу и вернись вверх.',
          ],
          breathing: 'Вдох — опускание, выдох — подъём.',
          commonMistake:
              'Падение назад с отрывом пятки и резкое «проваливание» в колено.',
          easierTip:
              'Придерживайся одной рукой за косяк двери или приседай на одной ноге до стула.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.lungeStandard:
        return ExerciseGuide(
          startPosition:
              'Встань прямо, стопы на ширине таза, пресс подтянут, взгляд перед собой.',
          steps: const [
            'Сделай широкий уверенный шаг вперёд (или назад) одной ногой.',
            'Опусти таз строго вертикально вниз до угла 90° в обоих коленях.',
            'Заднее колено останавливается в 2–3 см над полом (без удара!).',
            'Оттолкнись передней пяткой, вернись в стойку и поменяй ногу.',
          ],
          breathing: 'Вдох — опускание вниз, выдох — подъём в стойку.',
          commonMistake:
              'Узкая постановка стоп «по канату» (шатает в стороны) и завал груди на бедро.',
          easierTip:
              'Делай выпады на месте без шага, придерживаясь рукой за стул или стену.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.benchPress:
        return ExerciseGuide(
          startPosition:
              'Ляг спиной на скамью: стопы плотно упёрты в пол, лопатки сведены вместе, хват чуть шире плеч.',
          steps: const [
            'На вдохе подконтрольно опусти штангу/гантели к середине груди (локти под 45–60° к корпусу).',
            'Сделай микропаузу у груди без отбива.',
            'На выдохе мощно выжми вес вверх, не отрывая таз и лопатки от скамьи.',
            'В верхней точке полностью контролируй вес, не переразгибая резко локти.',
          ],
          breathing: 'Вдох — опускание к груди, выдох — жим вверх.',
          commonMistake:
              'Отрыв ягодиц от скамьи и разведение локтей в линию с плечами.',
          easierTip:
              'Начни с лёгких гантелей на полу (жим с пола безопаснее для плеч).',
          verifiedGifAsset: gif,
        );

      case Motion3DType.overheadPress:
        return ExerciseGuide(
          startPosition:
              'Встань или сядь ровно, гантели на уровне плеч, локти слегка выведены вперёд, пресс и ягодицы напряжены.',
          steps: const [
            'На выдохе выжми вес строго вертикально вверх над головой.',
            'Не прогибай сильно поясницу назад — рёбра «собраны» к тазу.',
            'В верхней точке бицепсы рядом с ушами, плечи не задирай слишком высоко.',
            'На вдохе плавно опусти гантели обратно к плечам.',
          ],
          breathing: 'Выдох — жим вверх, вдох — опускание к плечам.',
          commonMistake:
              'Сильный прогиб в пояснице и толчок весом за счёт спины.',
          easierTip:
              'Выполняй сидя со спинкой или с меньшим весом, контролируя корпус.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.deadliftHinge:
        return ExerciseGuide(
          startPosition:
              'Стопы на ширине таза, колени слегка мягкие, вес близко к бёдрам, лопатки сведены, спина идеально прямая.',
          steps: const [
            'На вдохе отводи таз строго назад (тазобедренный шарнир), наклоняя ровный корпус вперёд.',
            'Гриф/гантели скользят максимально близко к голеням, не отходя вперёд.',
            'Почувствуй хорошее натяжение задней поверхности бедра (до середины голени).',
            'На выдохе мощно подай таз вперёд и выпрямись, сжав ягодицы наверху.',
          ],
          breathing: 'Вдох — наклон вниз, выдох — выпрямление вверх.',
          commonMistake:
              'Округление поясницы «колесом» — при этом сразу снижай вес!',
          easierTip:
              'Отработай движение без веса, скользя ладонями по передней поверхности бёдер.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.bentOverRow:
        return ExerciseGuide(
          startPosition:
              'Наклони ровный корпус вперёд под углом ~45°, колени мягкие, руки с весом свободно опущены вниз.',
          steps: const [
            'На выдохе потяни локти назад вдоль корпуса строго к линии пояса (не к груди!).',
            'В верхней точке активно сведи лопатки вместе на 1 секунду.',
            'Шея продолжает линию спины — смотри в пол на 1.5 метра перед собой.',
            'На вдохе плавно опусти руки вниз, растягивая широчайшие мышцы спины.',
          ],
          breathing: 'Выдох — тяга к поясу, вдох — опускание.',
          commonMistake:
              'Рывки поясницей вверх-вниз и тяга одними бицепсами без работы лопаток.',
          easierTip:
              'Упрись одной рукой и коленом в диван/скамью и тяни гантель одной рукой.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.pullupBar:
        return ExerciseGuide(
          startPosition:
              'Повисни на перекладине хватом чуть шире плеч, корпус собран, ноги слегка скрещены сзади.',
          steps: const [
            'Сначала опусти плечи вниз и сведи лопатки (активный вис).',
            'На выдохе тянись грудью к перекладине, направляя локти вниз к рёбрам.',
            'Подними подбородок выше уровня перекладины без рывков ногами.',
            'На вдохе плавно опустись вниз за 2–3 секунды.',
          ],
          breathing: 'Выдох — подъём вверх, вдох — плавное опускание.',
          commonMistake:
              'Раскачка телом и недоход до полного разгибания внизу.',
          easierTip:
              'Используй фитнес-резину под колено или делай австралийские подтягивания на низкой перекладине.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.bicepCurl:
        return ExerciseGuide(
          startPosition:
              'Встань прямо, гантели в руках ладонями вперёд, локти плотно прижаты к бокам корпуса.',
          steps: const [
            'На выдохе согни руки в локтях, поднимая гантели к плечам без раскачки спины.',
            'Локти остаются на месте — не выводи их сильно вперёд.',
            'Напряги бицепс в верхней точке на полсекунды.',
            'На вдохе плавно разогни руки вниз.',
          ],
          breathing: 'Выдох — сгибание, вдох — опускание.',
          commonMistake:
              'Раскачка корпусом назад, чтобы «закинуть» слишком тяжёлый вес.',
          easierTip:
              'Поднимай гантели поочерёдно (сначала левой, потом правой).',
          verifiedGifAsset: gif,
        );

      case Motion3DType.kettlebellSwing:
        return ExerciseGuide(
          startPosition:
              'Стопы шире плеч, гиря/гантель в обеих руках перед собой, спина идеально прямая.',
          steps: const [
            'Отведи таз назад и пропусти гирю между ног близко к бёдрам (руки расслаблены как канаты).',
            'Мощным взрывным импульсом ягодиц вытолкни таз вперёд — гиря сама взлетает до уровня груди!',
            'Не поднимай гирю плечами — всю работу делают бёдра и ягодицы.',
            'Поймай движение на спаде и сразу уходи в следующий замах.',
          ],
          breathing: 'Резкий выдох в момент выталкивания таза вперёд.',
          commonMistake:
              'Приседание вместо тазобедренного наклона и скругление поясницы.',
          easierTip:
              'Начни с лёгкой гантели 4–6 кг, освоив резкий импульс тазом.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.gluteBridge:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на коврик, колени согнуты, стопы на ширине таза примерно в 20 см от ягодиц, руки вдоль тела.',
          steps: const [
            'Упрись пятками в пол и на выдохе подними таз вверх до прямой линии от плеч до колен.',
            'В верхней точке максимально сильно сожми ягодицы на 1–2 секунды.',
            'Не прогибай чрезмерно поясницу — рёбра остаются собранными.',
            'На вдохе плавно опусти таз обратно к полу.',
          ],
          breathing: 'Выдох — подъём таза, вдох — опускание.',
          commonMistake:
              'Опора на носки вместо пяток и переразгибание поясницы.',
          easierTip:
              'Делай без веса в спокойном темпе, фокусируясь на сжатии ягодиц.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.plankHold:
        return ExerciseGuide(
          startPosition:
              'Встань в упор на предплечья (локти строго под плечами) или на прямые руки. Подкрути таз, сожми пресс и ягодицы — тело вытянуто в одну прямую линию.',
          steps: const [
            'Толкни пол предплечьями/ладонями от себя, чтобы лопатки не «проваливались».',
            'Взгляд направлен в пол между руками — шея ровная, без залома.',
            'Удерживай живот подтянутым, не позволяя пояснице провисать вниз.',
            'Если выполняешь касания плеч или переходы — держи таз неподвижным, не раскачивайся из стороны в сторону.',
          ],
          breathing: 'Дыши ровно и спокойно носом — не задерживай дыхание в планке!',
          commonMistake:
              'Провисание поясницы вниз или слишком высоко поднятый «домиком» таз.',
          easierTip:
              'Опусти колени на коврик или поставь руки на возвышение (диван/скамью).',
          verifiedGifAsset: gif,
        );

      case Motion3DType.sidePlank:
        return ExerciseGuide(
          startPosition:
              'Ляг на бок, поставь нижний локоть строго под плечо. Ноги вытянуты в линию (стопа на стопе или верхняя чуть впереди для баланса).',
          steps: const [
            'На выдохе оторви таз от коврика, выстроив тело в ровную диагональную линию от пяток до макушки.',
            'Свободную руку вытяни вверх к потолку или поставь на пояс.',
            'Напрягай нижние косые мышцы живота и не заваливай корпус вперёд.',
            'Если делаешь динамику — плавно опусти таз на пару сантиметров и мощно вытолкни обратно вверх.',
          ],
          breathing: 'Ровное дыхание в статике; выдох — на каждом подъёме таза вверх.',
          commonMistake:
              'Проседание таза вниз к коврику и уход опорного локтя далеко от плеча.',
          easierTip:
              'Согни нижнее колено под 90° и обопрись им о коврик — нагрузка станет мягче.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.mountainClimbers:
        return ExerciseGuide(
          startPosition:
              'Прими упор лёжа на прямых руках: ладони строго под плечами, корпус вытянут в ровную планку, пресс жёстко собран.',
          steps: const [
            'На резком выдохе быстро подтяни одно колено вперёд к груди (или к противоположному локтю в кросс-варианте).',
            'Мгновенно верни ногу назад и без паузы вынеси второе колено вперёд.',
            'Сохраняй вес тела над ладонями — плечи не уходят назад.',
            'Держи таз на одной высоте: не подпрыгивай поясницей вверх-вниз.',
          ],
          breathing: 'Короткий ритмичный выдох на каждый вынос колена.',
          commonMistake:
              'Высоко задранный таз и потеря контроля над поясницей в быстром темпе.',
          easierTip:
              'Снизь темп до поочерёдных контролируемых шагов или поставь руки на устойчивое возвышение.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.deadBug:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на коврик. Голова и лопатки РАССЛАБЛЕННО лежат на полу! Вытяни прямые руки строго вверх к потолку, а колени согни под 90° над тазом (голени параллельно полу).',
          steps: const [
            'Плотно прижми поясницу к коврику (убери любой просвет под спиной) и напряги глубокий пресс.',
            'На медленном выдохе одновременно опусти ПРАВУЮ руку за голову и выпрями ЛЕВУЮ ногу низко над полом (не касаясь пяткой пола).',
            'Левая рука и правое колено в этот момент остаются полностью неподвижными!',
            'На вдохе подконтрольно верни руку и ногу в центр и повтори для другой пары (левая рука + правая нога).',
          ],
          breathing: 'Длинный контролируемый выдох при вытяжении руки и ноги, спокойный вдох при возврате в центр.',
          commonMistake:
              'Отрыв поясницы от коврика (прогиб в спине) или отрыв головы и шеи от пола — голова лежит спокойно!',
          easierTip:
              'Опускай выпрямленную ногу не так низко (под углом 45°) или касайся пяткой коврика с согнутым коленом.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.lyingLegRaise:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на коврик: голова и лопатки лежат на полу, руки вытянуты вдоль тела (ладони вниз или под ягодицами для опоры поясницы).',
          steps: const [
            'Прижми поясницу к коврику и выпрями ноги (можно слегка смягчить колени).',
            'На выдохе подними прямые ноги вверх до вертикали (или выполняй поочерёдные «Ножницы» в нижней амплитуде).',
            'На вдохе МЕДЛЕННО опускай ноги вниз, останавливаясь в той точке, пока поясница плотно прижата к полу.',
            'Не бросай пятки на пол — держи нижний пресс в постоянном напряжении.',
          ],
          breathing: 'Выдох на подъёме ног, плавный вдох при подконтрольном опускании.',
          commonMistake:
              'Сильный прогиб и отрыв поясницы от коврика в нижней точке (перегружает спину).',
          easierTip:
              'Чуть сильнее согни колени и не опускай ноги ниже угла 45° от пола.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.hangingLegRaise:
        return ExerciseGuide(
          startPosition:
              'Повисни на перекладине прямым хватом на ширине плеч. Опусти лопатки вниз (активный вис), полностью останови раскачку тела.',
          steps: const [
            'На выдохе подтяни таз вперёд и подними прямые ноги (или колени) выше параллели с полом — к перекладине.',
            'Ключевой секрет: именно ПОДКРУЧИВАЙ ТАЗ вверх, чтобы работал пресс, а не только сгибатели бедра.',
            'Задержись на долю секунды в верхней точке.',
            'На вдохе медленно и подконтрольно опусти ноги вниз, не допуская маятниковой раскачки.',
          ],
          breathing: 'Мощный выдох при подъёме ног и подкручивании таза, вдох при опускании.',
          commonMistake:
              'Сильная раскачка корпусом по инерции и подъём ног только до 60° без подкручивания таза.',
          easierTip:
              'Сначала выполняй подъём согнутых коленей к груди, постепенно выпрямляя ноги.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.russianTwist:
        return ExerciseGuide(
          startPosition:
              'Сядь на коврик, согни колени (пятки на полу или приподняты на 10 см для усложнения). Отклони прямую спину назад примерно на 45°, руки сложены перед грудью.',
          steps: const [
            'Держи грудь раскрытой, а пресс плотно подтянутым — не сутуль поясницу.',
            'На выдохе поверни ВЕСЬ плечевой пояс и грудную клетку вправо, касаясь руками воздуха или коврика сбоку от бедра.',
            'Взгляд следует за руками — так в работу полноценно включаются косые мышцы.',
            'Плавно, без рывков, переведи корпус на другую сторону влево и продолжай в ровном темпе.',
          ],
          breathing: 'Короткий выдох на каждом повороте в сторону, вдох при проходе центра.',
          commonMistake:
              'Махи только руками из стороны в сторону при неподвижных плечах и круглой спине.',
          easierTip:
              'Оставь обе пятки уверенно стоящими на коврике и уменьши угол наклона спины.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.quadrupedGluteKick:
        final isHydrant = ex.name.toLowerCase().contains('гидрант');
        return ExerciseGuide(
          startPosition:
              'Встань на четвереньки на коврик: ладони строго под плечами, колени под тазом. Спина абсолютно ровная, пресс слегка подтянут.',
          steps: isHydrant
              ? const [
                  'Сохраняя угол 90° в колене, на выдохе отведи рабочее бедро строго В СТОРОНУ до параллели с полом.',
                  'Не заваливай таз на опорную сторону — держи оба плеча и таз параллельно коврику.',
                  'Сделай секундную паузу в верхней точке, сжимая среднюю ягодичную мышцу.',
                  'На вдохе плавно верни колено вниз (не касаясь пола) и продолжай подход.',
                ]
              : const [
                  'На выдохе вытолкни согнутую или прямую ногу назад и вверх пяткой к потолку.',
                  'Останови движение, когда бедро выйдет в одну линию со спиной — не прогибай поясницу!',
                  'Максимально сожми ягодицу в верхней точке на 1 секунду.',
                  'На вдохе подконтрольно верни колено под таз и повтори.',
                ],
          breathing: 'Выдох на отведении/махе ноги вверх, вдох при возврате колена.',
          commonMistake:
              'Сильный прогиб в пояснице и перекос корпуса на одну руку ради большей амплитуды.',
          easierTip:
              'Уменьши амплитуду маха и сосредоточься на жёсткой фиксации корпуса и поясницы.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.crunchSitup:
      case Motion3DType.bicycleLegRaise:
        final lowName = ex.name.toLowerCase();
        if (lowName.contains('касание пяток')) {
          return ExerciseGuide(
            startPosition:
                'Ляг на спину на коврик, ноги согнуты в коленях, стопы на ширине таза. Руки вытянуты вдоль корпуса, лопатки слегка приподняты над полом.',
            steps: const [
              'На выдохе наклони корпус строго вбок и потянись правой ладонью к правой пятке.',
              'Почувствуй сжатие правого бока (косых мышц живота), не роняя плечи на пол.',
              'Плавно вернись через центр и сразу потянись левой ладонью к левой пятке.',
              'Взгляд в потолок — шея расслаблена, подбородок не прижат к груди.',
            ],
            breathing: 'Короткий выдох на каждом касании пятки, вдох при смене стороны.',
            commonMistake:
                'Подъём головы рывком вместо бокового сгибания в талии.',
            easierTip:
                'Поставь стопы чуть ближе к ягодицам, чтобы сократить дистанцию до пяток.',
            verifiedGifAsset: gif,
          );
        }
        if (lowName.contains('молитва') || lowName.contains('верхнем блоке')) {
          return ExerciseGuide(
            startPosition:
                'Встань на колени перед верхним блоком, возьми канатную рукоять и зафиксируй кисти у висков/лба. Таз неподвижно зафиксирован над коленями.',
            steps: const [
              'На выдохе скрути грудной отдел вниз — тяни локти к коленям за счёт сильного сокращения пресса.',
              'Таз остаётся на месте (не садись на пятки и не кланяйся прямой спиной!).',
              'Сделай паузу в нижней точке с максимальным сжатием кубиков пресса.',
              'На вдохе плавно раскрутись обратно вверх, сохраняя натяжение троса.',
            ],
            breathing: 'Глубокий выдох на скручивании вниз, вдох при возврате вверх.',
            commonMistake:
                'Наклоны прямой спиной за счёт тазобедренных суставов (работают бёдра вместо пресса).',
            easierTip:
                'Поставь умеренный вес и сфокусируйся именно на скручивании грудной клетки «калачиком».',
            verifiedGifAsset: gif,
          );
        }
        if (lowName.contains('велосипед')) {
          return ExerciseGuide(
            startPosition:
                'Ляг на спину, поясница плотно прижата к коврику. Ладони мягко касаются висков (локти широко), ноги приподняты над полом.',
            steps: const [
              'На выдохе приподними лопатки и потянись ПРАВЫМ плечом (не локтем!) к левому колену, одновременно выпрямляя правую ногу.',
              'Почувствуй работу косых мышц и сразу плавно смени сторону: левое плечо к правому колену.',
              'Двигайся ритмично и подконтрольно — без хаотичного «болтания» ногами.',
              'Поясница всегда остаётся прижатой к коврику, шею руками не тяни.',
            ],
            breathing: 'Ритмичный выдох на каждом скручивании (раз-два, выдох-выдох).',
            commonMistake:
                'Сведение локтей перед лицом и тяга руками за затылок.',
            easierTip:
                'Держи выпрямляемую ногу выше (под 45° к полу) и немного замедли темп.',
            verifiedGifAsset: gif,
          );
        }
        if (lowName.contains('v-up') || lowName.contains('v-складк')) {
          return ExerciseGuide(
            startPosition:
                'Ляг на спину на коврик, полностью вытянись в прямую линию: прямые руки за головой, прямые ноги вместе чуть над полом.',
            steps: const [
              'На мощном выдохе ОДНОВРЕМЕННО подними прямые ноги и корпус вверх, складываясь в букву «V».',
              'Тянись ладонями к носкам стоп, удерживая равновесие на ягодицах.',
              'Сделай короткую фиксацию в верхней точке на сжатом прессе.',
              'На вдохе плавно и подконтрольно раскройтесь обратно, не падая спиной на пол.',
            ],
            breathing: 'Мощный выдох на складывании в «V», вдох при плавном опускании.',
            commonMistake:
                'Слишком сильный мах с ударом поясницы о коврик на возврате.',
            easierTip:
                'Выполняй поочерёдную складку к одной ноге или слегка сгибай колени в подъёме.',
            verifiedGifAsset: gif,
          );
        }
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на коврик, колени согнуты, стопы стоят на полу. Поясница плотно прижата, пальцы слегка касаются висков (не дави на затылок!).',
          steps: const [
            'На выдохе плавно скрути верх корпуса, отрывая лопатки от пола и подтягивая рёбра к тазу.',
            'Подбородок смотрит вверх в потолок — между подбородком и грудью сохраняй пространство в кулак.',
            'Задержись на секунду в пике сокращения пресса.',
            'На вдохе подконтрольно опусти лопатки обратно на коврик.',
          ],
          breathing: 'Мощный выдох на каждом скручивании, спокойный вдох при опускании.',
          commonMistake:
              'Рывок шеей руками и подъём корпуса за счёт инерции.',
          easierTip:
              'Скрести руки на груди или скользи ладонями по бёдрам к коленям.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.supermanBirdDog:
      case Motion3DType.bearCrabCrawl:
        return ExerciseGuide(
          startPosition:
              'Расположись на коврике (лёжа на животе для «Супермена» или на четвереньках с прямой спиной для «Птицы-собаки / Медведя»).',
          steps: const [
            'На выдохе плавно вытяни руки и ноги (или противоположную руку и ногу) в длину, а не только вверх.',
            'Взгляд в пол, шея длинная и без залома назад.',
            'Зафиксируй верхнюю точку на 1 секунду, чувствуя мышцы спины и ягодиц.',
            'Подконтрольно вернись в исходную позицию.',
          ],
          breathing: 'Выдох на подъёме/вытяжении, вдох при возврате.',
          commonMistake:
              'Резкие рывки поясницей и запрокидывание головы назад.',
          easierTip:
              'Поднимай отдельно сначала только руки, потом только ноги.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.burpeeFull:
        return ExerciseGuide(
          startPosition:
              'Встань прямо, стопы на ширине плеч, руки вдоль корпуса.',
          steps: const [
            'Присядь и уверенно поставь ладони на пол перед стопами.',
            'Прыжком (или шагом) отбрось ноги назад в ровную планку без прогиба в пояснице.',
            'Прыжком (или шагом) подтяни стопы обратно к рукам.',
            'Выпрямись и сделай лёгкий прыжок вверх с хлопком над головой.',
          ],
          breathing: 'Выдох при выходе в планку и выдох на прыжке вверх.',
          commonMistake:
              'Провал таза в планке и жёсткое приземление на прямые колени.',
          easierTip:
              'Убери прыжки — делай шагом назад, шагом вперёд и подъём на носки!',
          verifiedGifAsset: gif,
        );

      case Motion3DType.cardioJacksRun:
        return ExerciseGuide(
          startPosition:
              'Встань прямо, колени слегка мягкие, корпус собран, плечи опущены.',
          steps: const [
            'Выполняй ритмичные лёгкие движения на передней части стоп (приземляйся тихо, как кошка!).',
            'Синхронизируй активную работу рук с движением ног для максимального жиросжигания.',
            'Держи пресс подтянутым и не сутуль спину.',
            'Сохраняй ровный темп до сигнала окончания таймера.',
          ],
          breathing: 'Свободное ритмичное дыхание — вдох носом, выдох ртом.',
          commonMistake:
              'Жёсткие удары пятками об пол на прямых ногах.',
          easierTip:
              'Замени прыжки быстрыми приставными шагами в стороны без отрыва обеих ног.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaWarrior1:
        return ExerciseGuide(
          startPosition:
              'Встань в начале коврика и сделай широкий шаг назад одной ногой (~1–1.2 м), заднюю стопу разверни под 45° наружу.',
          steps: const [
            'Согни переднее колено строго до 90° прямо над пяткой (колено не заваливается внутрь!).',
            'Задняя нога полностью выпрямлена и сильна — внешний край задней стопы плотно прижат к коврику.',
            'Разверни таз и грудную клетку строго вперёд (таз «закрыт»), подкрути слегка копчик.',
            'На вдохе вытяни ОБЕ руки высоко вверх вдоль ушей, плечи опущены вниз, взгляд вперёд или чуть вверх.',
          ],
          breathing: 'Глубокий вдох — вытяжение за руками вверх, выдох — устойчивое погружение в выпад.',
          commonMistake:
              'Заднее колено согнуто, поясница чрезмерно прогнута или плечи зажаты у ушей.',
          easierTip:
              'Сделай шаг чуть короче и поставь стопы чуть шире по ширине таза для уверенного баланса.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaWarrior2:
        return ExerciseGuide(
          startPosition:
              'Встань широко поперёк коврика (~1.2 м): передняя стопа смотрит строго вперёд, задняя развёрнута почти под 90°.',
          steps: const [
            'Согни переднее колено до угла 90° ровно над щиколоткой, направляя колено к мизинцу (не заваливай внутрь!).',
            'Задняя нога прямая и сильная; таз и корпус раскрыты строго в сторону.',
            'Вытяни обе руки в ОДНУ горизонтальную прямую параллельно полу на уровне плеч, ладони вниз.',
            'Поверни голову и зафиксируй спокойный взгляд поверх кончиков пальцев передней руки.',
          ],
          breathing: 'Ровное глубокое дыхание: 4 сек вдох, 5 сек выдох — плечи расслаблены.',
          commonMistake:
              'Наклон корпуса вперёд за передней рукой (корпус должен стоять строго вертикально над тазом!).',
          easierTip:
              'Уменьши глубину выпада и периодически опускай руки на 2 секунды, если устают плечи.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaWarrior3:
        return ExerciseGuide(
          startPosition:
              'Встань на одну сильную опорную ногу, пресс подтянут, руки вытянуты вперёд или сложены у груди.',
          steps: const [
            'На выдохе плавно наклони прямой корпус вперёд, одновременно поднимая прямую заднюю ногу вверх.',
            'Выстрой тело в ровную горизонтальную букву «Т» от кончиков пальцев рук до пятки задней ноги.',
            'Держи таз закрытым (обе подвздошные кости смотрят строго вниз в коврик, не разворачивай бедро вверх!).',
            'Смотри в пол перед собой, удерживая баланс 3–5 спокойных вдохов.',
          ],
          breathing: 'Ровное спокойное дыхание — взгляд в неподвижную точку на коврике помогает балансу.',
          commonMistake:
              'Раскрытие таза в сторону и округление спины.',
          easierTip:
              'Держи руки в Намасте у груди или слегка касайся пальцами спинки стула.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaTree:
        return ExerciseGuide(
          startPosition:
              'Встань прямо в Позу Горы, перенеси вес на левую стопу, сфокусируй взгляд на одной точке перед собой.',
          steps: const [
            'Согни правую ногу, раскрой колено в сторону и прижми стопу к внутреннему бедру или голени опорной ноги (НИКОГДА не дави в сам коленный сустав!).',
            'Выровняй таз и втяни живот — почувствуй устойчивую ось от пятки до макушки.',
            'Сложи ладони в Намасте у груди, затем на вдохе плавно вытяни руки вверх над головой.',
            'Дыши глубоко и спокойно, затем аккуратно поменяй сторону.',
          ],
          breathing: 'Мягкий глубокий вдох вверх и устойчивый длинный выдох.',
          commonMistake:
              'Давление стопой прямо в бок опорного колена и завал таза в сторону.',
          easierTip:
              'Поставь носок согнутой ноги на коврик у щиколотки (пятка опирается о лодыжку) — баланс сразу станет лёгким!',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaTriangle:
        return ExerciseGuide(
          startPosition:
              'Широкая стойка с ПРЯМЫМИ ногами: передняя стопа смотрит вперёд, задняя развёрнута под 45–60°, руки вытянуты в стороны.',
          steps: const [
            'Потянись корпусом вперёд за передней рукой, удлиняя оба бока.',
            'Плавно наклонись СТРОГО ВБОК (представь, что ты стоишь между двух стеклянных стен!).',
            'Опусти нижнюю ладонь на голень, щиколотку или блок, а верхнюю руку вытяни вертикально вверх к потолку.',
            'Раскрой грудную клетку вверх и переведи взгляд на верхнюю ладонь (или вперёд, если устаёт шея).',
          ],
          breathing: 'Глубокое дыхание в раскрытую верхнюю сторону грудной клетки.',
          commonMistake:
              'Завал грудью вниз к полу ради того, чтобы дотянуться до пола (лучше выше на голени, но с ровной спиной!).',
          easierTip:
              'Держи нижнюю руку на уровне колена/середины голени и чуть смягчи переднее колено.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaChair:
        return ExerciseGuide(
          startPosition:
              'Встань прямо, стопы вместе (или на ширине таза для комфорта), спина вытянута.',
          steps: const [
            'На выдохе отведи таз глубоко назад, словно садишься на невидимый стул позади себя.',
            'Перенеси вес в ПЯТКИ — пальцы ног должны легко отрываться от коврика.',
            'На вдохе вытяни обе руки вверх в одну ровную линию с прямой спиной, плечи опущены.',
            'Слегка подкрути копчик, убери лишний прогиб поясницы и удерживай сильные ноги.',
          ],
          breathing: 'Спокойное ровное дыхание, не зажимая плечи и шею.',
          commonMistake:
              'Колени сильно выходят вперёд за носки и вес переносится на переднюю часть стопы.',
          easierTip:
              'Поставь стопы на ширине плеч и держи ладони в Намасте перед грудью.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaPigeon:
        return ExerciseGuide(
          startPosition:
              'Из упора на ладонях выведи правое колено вперёд к правому запястью, уложив голень поперёк коврика.',
          steps: const [
            'Вытяни левую (заднюю) ногу строго прямо назад по центру коврика, носок вытянут.',
            'Выровняй таз так, чтобы оба бедра смотрели вперёд (не заваливайся полностью на правую ягодицу).',
            'На вдохе раскрой грудь вверх, удлиняя спину.',
            'На выдохе плавно наклонись вперёд на предплечья и расслабь ягодицу/таз на 5–6 глубоких вдохов.',
          ],
          breathing: 'Медленный длинный выдох прямо в зону натяжения ягодицы.',
          commonMistake:
              'Резкая боль в переднем колене (при дискомфорте подтяни пятку ближе к тазу!).',
          easierTip:
              'Подложи свёрнутое полотенце под ягодицу согнутой ноги — поза сразу станет комфортной.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaButterfly:
        return ExerciseGuide(
          startPosition:
              'Сядь на коврик на седалищные кости, согни колени и соедини подошвы стоп вместе перед собой.',
          steps: const [
            'Обхвати стопы руками и вытяни макушку строго вверх (спина прямая, без сутулости!).',
            'На выдохе мягко позволяй коленям опускаться ниже к полу под собственным весом.',
            'Можно добавить лёгкий плавный наклон прямой спиной вперёд для углубления растяжки.',
            'Не дави резко руками на колени — работай мягко через дыхание.',
          ],
          breathing: 'Глубокий вдох вверх → длинный выдох с расслаблением внутренней поверхности бёдер.',
          commonMistake:
              'Округлённая поясница и резкие пружинящие рывки коленями.',
          easierTip:
              'Отодвинь стопы чуть дальше от таза (ромбом) или сядь на край сложенного пледа.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaBoat:
        return ExerciseGuide(
          startPosition:
              'Сядь на коврик, колени согнуты, стопы на полу, спина идеально прямая, грудь раскрыта.',
          steps: const [
            'Отклони ровный корпус назад примерно на 45°, найдя баланс на седалищных костях (не на копчике!).',
            'Подними ноги вверх (голени параллельно полу или полностью выпрями ноги в букву «V»).',
            'Вытяни обе руки вперёд параллельно коврику ладонями внутрь, плечи опущены.',
            'Удерживай сильный пресс и прямую спину без округления поясницы.',
          ],
          breathing: 'Ровное спокойное дыхание — не задерживай воздух!',
          commonMistake:
              'Круглая спина «колесом» и напряжение шеи.',
          easierTip:
              'Оставь колени согнутыми под 90° или мягко придерживай себя ладонями под бёдрами.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaChildPose:
        return ExerciseGuide(
          startPosition:
              'Встань на колени на коврик, соедини большие пальцы стоп и мягко опусти таз на пятки.',
          steps: const [
            'Разведи колени чуть шире корпуса, чтобы животу и груди было свободно дышать.',
            'Вытяни обе руки далеко вперёд по коврику и мягко опусти лоб на пол.',
            'Полностью расслабь шею, плечи и поясницу.',
            'С каждым вдохом чувствуй, как мягко расширяется спина, а на выдохе таз тяжелее опускается к пяткам.',
          ],
          breathing: 'Глубокое восстановительное дыхание в поясницу (вдох 4 сек / выдох 6 сек).',
          commonMistake:
              'Зажатые у ушей плечи и напряжённая шея.',
          easierTip:
              'Подложи сложенное полотенце между голенями и ягодицами или под лоб.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaCobra:
        return ExerciseGuide(
          startPosition:
              'Ляг на живот на коврик, ноги вытянуты назад, ладони стоят под плечами, локти прижаты к рёбрам.',
          steps: const [
            'На вдохе мягко включи мышцы спины и плавно приподними грудную клетку от коврика.',
            'Опусти плечи далеко вниз от ушей, вытягивая макушку вперёд и вверх.',
            'Таз и бёдра остаются расслабленно прижаты к коврику (в Собаке мордой вверх — колени и таз на весу).',
            'На выдохе плавно опустись обратно вниз без резкого падения.',
          ],
          breathing: 'Вдох — раскрытие грудной клетки вверх, выдох — плавный спуск.',
          commonMistake:
              'Заламывание поясницы и задирание плеч к ушам на полностью прямых руках.',
          easierTip:
              'Опирайся на предплечья (Поза Сфинкса) — идеально безопасно для поясницы.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchHipFlexorLunge:
        return ExerciseGuide(
          startPosition:
              'Встань в низкий выпад на коврике: заднее колено мягко стоит на полу, передняя голень строго вертикальна (90°).',
          steps: const [
            'Слегка подкрути копчик под себя и напряги ягодицу задней ноги — ты сразу почувствуешь мягкое вытяжение спереди бедра!',
            'На выдохе плавно подай таз чуть вперёд и вниз без прогиба в пояснице.',
            'Подними руки вверх над головой, раскрывая грудную клетку.',
            'Задержись в приятном натяжении (6 из 10) и плавно поменяй ногу.',
          ],
          breathing: 'Спокойный длинный выдох при опускании таза вниз.',
          commonMistake:
              'Сильный прогиб в пояснице вместо работы тазом и сгибателями бедра.',
          easierTip:
              'Подложи свёрнутый коврик под заднее колено и держи руки на переднем бедре.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchSplitHamstring:
        return ExerciseGuide(
          startPosition:
              'Из низкого выпада перенеси таз назад, выпрямив переднюю ногу на пятку, ладони на полу или блоках по бокам.',
          steps: const [
            'Потяни носок передней ноги на себя и выпрями спину (тянущее ощущение по всей задней поверхности бедра).',
            'На выдохе мягко скользи пяткой чуть вперёд, сохраняя таз максимально ровным.',
            'Никогда не опускайся через острую боль — держи комфортное вытяжение 6–7 из 10.',
            'Задержись, подыши глубоко и аккуратно вернись в полушпагат.',
          ],
          breathing: 'Длинный расслабляющий выдох — мышцы удлиняются только на расслаблении.',
          commonMistake:
              'Резкие рывки вниз и сильное округление поясницы.',
          easierTip:
              'Оставайся в полушпагате (заднее колено на полу под 90°) — это даёт 100% пользы безопасно!',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchStandingQuad:
        return ExerciseGuide(
          startPosition:
              'Встань прямо на одну опорную ногу (можно придержаться свободной рукой за стену или стул).',
          steps: const [
            'Согни вторую ногу назад и аккуратно возьмись одноимённой рукой за стопу/подъём.',
            'Сведи оба колена строго рядом — не уводи согнутое колено в сторону!',
            'Мягко подтяни пятку к ягодице и слегка подай таз вперёд.',
            'Держи спину ровной и спокойно дыши, чувствуя растяжение передней части бедра.',
          ],
          breathing: 'Ровное глубокое дыхание без задержек.',
          commonMistake:
              'Сильный прогиб в пояснице и разведённые в стороны колени.',
          easierTip:
              'Держись свободной рукой за стену, чтобы полностью расслабить рабочую ногу.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaSeatedTwist:
        return ExerciseGuide(
          startPosition:
              'Сядь на коврик с прямой спиной: левая нога вытянута вперёд, правая согнута и перешагнула стопой через левое колено.',
          steps: const [
            'На вдохе вытяни позвоночник максимально вверх за макушкой.',
            'Поставь правую ладонь на пол за спиной для опоры, а левым локтем/рукой мягко упрись снаружи правого колена.',
            'На выдохе плавно скрути грудной отдел вправо (скручивается грудь, а не поясница!).',
            'Удерживай мягкое вытяжение на каждом вдохе и скручивание на выдохе.',
          ],
          breathing: 'Вдох — рост вверх, выдох — мягкий поворот на пару градусов.',
          commonMistake:
              'Скручивание с круглой сгорбленной спиной и рывок рукой за колено.',
          easierTip:
              'Просто обними согнутое колено рукой вместо упора локтем.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaLegsUp:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на коврик (можно рядом со стеной), плечи и затылок свободно расслаблены.',
          steps: const [
            'Плавно подними обе прямые ноги вертикально вверх под углом 90°.',
            'Раскрой руки в стороны ладонями вверх, отпустив всё напряжение в плечах.',
            'Позволь ногам отдыхать — отличная разгрузка вен, поясницы и нервной системы.',
            'Дыши медленно и глубоко до завершения таймера.',
          ],
          breathing: 'Медленный вдох 4 сек → мягкий длинный выдох 6 сек.',
          commonMistake:
              'Напряжённые плечи и подтянутый к груди подбородок.',
          easierTip:
              'Положи голени на край дивана или обопри ноги прямо на стену.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchNeckTilt:
        return ExerciseGuide(
          startPosition:
              'Встань или сядь с ровной спиной, опусти оба плеча вниз от ушей, челюсть расслаблена.',
          steps: const [
            'Медленно наклони ухо к плечу без поднятия плеча вверх.',
            'Для мягкого углубления положи ладонь на висок (только вес руки, без давления!).',
            'Противоположным плечом и пальцами мягко тянись вниз к полу.',
            'Задержись на 2–3 спокойных выдоха и плавно смени сторону.',
          ],
          breathing: 'Медленный вдох носом → мягкий выдох с расслаблением трапеции.',
          commonMistake: 'Резкие рывки головой и закидывание шеи далеко назад.',
          easierTip: 'Делай наклоны без помощи рук в комфортной малой амплитуде.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchShoulderCircles:
        return ExerciseGuide(
          startPosition:
              'Встань прямо, стопы на ширине плеч, колени мягкие, корпус собран.',
          steps: const [
            'На вдохе подними плечи вверх к ушам, затем плавно отведи максимально назад.',
            'Сведи лопатки и мягко опусти плечи вниз, раскрывая грудную клетку.',
            'Выполняй большие контролируемые круги без прогиба в пояснице.',
            'Добавь плавное вращение руками для полного разогрева плечевых суставов.',
          ],
          breathing: 'Вдох при подъёме плеч, свободный выдох при опускании назад.',
          commonMistake: 'Торопливые дёрганые движения с выдвинутой вперёд головой.',
          easierTip: 'Положи кончики пальцев на плечи и рисуй плавные круги локтями.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchChestDoorway:
        return ExerciseGuide(
          startPosition:
              'Встань ровно, стопы в мягком разноименном шаге, грудь расправлена.',
          steps: const [
            'Отведи согнутые или прямые руки назад (в дверном проёме, у шведской стенки или в замке за спиной).',
            'Сведи лопатки к позвоночнику и мягко подай грудную клетку вперёд.',
            'Плечи держи опущенными вниз — не зажимай шею.',
            'Дыши глубоко в грудную клетку, чувствуя раскрытие грудных и передних дельт.',
          ],
          breathing: 'Глубокий вдох в грудь → длинный расслабляющий выдох.',
          commonMistake: 'Сильный прогиб в пояснице вместо раскрытия грудного отдела.',
          easierTip: 'Если замок за спиной не сходится — возьми в руки полотенце или ремень.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchTricepOverhead:
        return ExerciseGuide(
          startPosition:
              'Встань или сядь с прямой спиной, подтяни живот, рёбра не вываливаются вперёд.',
          steps: const [
            'Подними одну руку вверх, согни в локте и опусти ладонь строго между лопаток.',
            'Второй рукой аккуратно обхвати поднятый локоть сверху.',
            'На выдохе мягко потяни локоть за голову и чуть внутрь — без боли в плече.',
            'Держи голову ровно, не наклоняя подбородок к груди, затем поменяй руку.',
          ],
          breathing: 'Спокойное ровное дыхание без задержек.',
          commonMistake: 'Затылок давит на руку, выдвигая голову вперёд.',
          easierTip: 'Тяни локоть минимально — достаточно лёгкого ощущения в задней части плеча.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchWristsForearms:
        return ExerciseGuide(
          startPosition:
              'Встань прямо, плечи опущены и расслаблены.',
          steps: const [
            'Вытяни прямую руку перед собой ладонью вперёд (пальцы вверх или вниз).',
            'Свободной ладонью мягко потяни пальцы вытянутой руки на себя.',
            'Удерживай локоть прямым, чувствуя приятное вытяжение по всей длине предплечья.',
            'Через 15–20 секунд разверни кисть тыльной стороной и повтори на вторую руку.',
          ],
          breathing: 'Ровное спокойное дыхание.',
          commonMistake: 'Слишком сильное давление на кончики пальцев (дави ближе к основанию ладони).',
          easierTip: 'Слегка согни локоть, если натяжение в запястье слишком острое.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchSideBookOpen:
        return ExerciseGuide(
          startPosition:
              'Ляг на бок на коврик, колени согнуты под 90° и сложены друг на друга, руки вытянуты перед собой.',
          steps: const [
            'Прижми оба колена к полу (можно положить сверху подушку или придерживать нижней рукой).',
            'На вдохе подними верхнюю прямую руку дугой к потолку.',
            'На выдохе раскрой руку назад как «книжку», провожая ладонь взглядом.',
            'Не отрывай колени от пола — скручивается именно грудной отдел позвоночника!',
          ],
          breathing: 'Вдох вверх → длинный выдох при раскрытии груди назад.',
          commonMistake: 'Верхнее колено улетает вверх вслед за рукой (тогда грудной отдел не раскрывается).',
          easierTip: 'Согни верхнюю руку в локте и опускай плечо только до комфортной точки.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchPuppyPose:
        return ExerciseGuide(
          startPosition:
              'Встань на четвереньки на коврик: колени строго под тазобедренными суставами.',
          steps: const [
            'Оставь таз ВЫСОКО строго над коленями (не садись на пятки, как в Позе ребёнка!).',
            'Пройди ладонями далеко вперёд по коврику, вытягивая руки в длину.',
            'На выдохе мягко опускай грудную клетку, подмышки и лоб к коврику.',
            'Дыши глубоко в верхнюю часть спины и плечи.',
          ],
          breathing: 'Вдох в лопатки → длинный выдох, грудь тает чуть ниже.',
          commonMistake: 'Увод таза назад на пятки и чрезмерный залом в пояснице.',
          easierTip: 'Подложи под грудь или лоб сложенное полотенце или подушку.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchKneesToChest:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на коврик, затылок и плечи полностью расслаблены на полу.',
          steps: const [
            'Подтяни оба согнутых колена к груди и мягко обними их руками под коленями или за голени.',
            'На выдохе аккуратно прижми бёдра чуть ближе к животу, чувствуя удлинение поясницы.',
            'Можешь выполнять еле заметные плавные покачивания влево-вправо для массажа крестца.',
            'Плечи и шея остаются полностью расслабленными на коврике.',
          ],
          breathing: 'Мягкий глубокий выдох на подтягивании коленей.',
          commonMistake: 'Отрыв головы от коврика и напряжение в шее.',
          easierTip: 'Подтягивай по одному колену поочерёдно, оставляя вторую стопу на полу.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchSupineFigureFour:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину, колени согнуты, стопы на коврике.',
          steps: const [
            'Положи правую щиколотку поверх левого колена, раскрыв правое колено в сторону (форма «четвёрки»).',
            'Продень руки и обхвати левое бедро сзади, мягко подтягивая конструкцию к груди.',
            'Держи стопу верхней ноги слегка натянутой на себя — это защищает коленный сустав.',
            'Расслабь плечи на полу и дыши в глубокое вытяжение ягодицы, затем смени сторону.',
          ],
          breathing: 'Ровный вдох → глубокий выдох с расслаблением ягодичных мышц.',
          commonMistake: 'Напряжённая шея и подкрученный высоко в воздух копчик.',
          easierTip: 'Оставь нижнюю стопу на полу или упри её в стену вместо подтягивания руками.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchSeatedSingleLeg:
        return ExerciseGuide(
          startPosition:
              'Сядь на коврик: одна нога вытянута прямо вперёд, вторая согнута в колене, стопа прижата к внутреннему бедру.',
          steps: const [
            'На вдохе вытяни позвоночник вверх и разверни грудь строго в сторону прямой ноги.',
            'На выдохе начни наклон от тазобедренных суставов — тянись животом к бедру, а не лбом к колену.',
            'Положи ладони на голень, стопу или используй полотенце/ремень.',
            'Дыши спокойно, мягко углубляя наклон, затем поменяй ногу.',
          ],
          breathing: 'Вдох — удлинение спины, выдох — плавный наклон.',
          commonMistake: 'Круглая горбатая спина и рывки руками за носок.',
          easierTip: 'Слегка согни прямую ногу в колене и накинь полотенце на стопу.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchSupineHamstring:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на коврик, поясница мягко прижата к полу.',
          steps: const [
            'Подними одну прямую ногу вверх к потолку, накинув полотенце/ремень на стопу или взявшись руками за бедро.',
            'Вторая нога лежит ровно на полу (или согнута стопой на полу для комфорта поясницы).',
            'На выдохе мягко подтягивай ногу ближе к себе, сохраняя колено почти прямым.',
            'Плечи и голова спокойно лежат на коврике, затем смени ногу.',
          ],
          breathing: 'Спокойный вдох → плавный выдох с расслаблением задней поверхности бедра.',
          commonMistake: 'Отрыв плеч и головы от пола ради касания стопы.',
          easierTip: 'Согни нижнюю ногу и поставь её стопой на коврик — это сразу разгрузит поясницу.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchStraddlePancake:
        return ExerciseGuide(
          startPosition:
              'Сядь на коврик и разведи прямые ноги широко в стороны (комфортный угол «V»), носки смотрят строго вверх.',
          steps: const [
            'Выпрями спину на вдохе, слегка провернув таз вперёд.',
            'Поставь ладони перед собой на пол и на выдохе плавно шагай руками вперёд.',
            'Следи, чтобы колени и носки не заваливались внутрь.',
            'Удерживай мягкое вытяжение внутренней поверхности бёдер (6 из 10), без рывков.',
          ],
          breathing: 'Глубокий вдох → длинный расслабленный выдох.',
          commonMistake: 'Округление поясницы назад с завалом на копчик.',
          easierTip: 'Сядь на край сложенного пледа или подушки — таз сразу наклонится вперёд.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchFrogPose:
        return ExerciseGuide(
          startPosition:
              'Встань на четвереньки на мягком коврике и медленно разведи колени широко в стороны.',
          steps: const [
            'Выстрой голени строго параллельно друг другу под углом 90° к бёдрам, внутренние края стоп на полу.',
            'Опустись на предплечья перед собой, удерживая спину нейтральной.',
            'На выдохе плавно и микроскопически подай таз назад — раскроется внутренняя поверхность бёдер.',
            'Дыши ровно и выходи из позы очень аккуратно, сначала подавая вес вперёд на руки.',
          ],
          breathing: 'Медленный глубокий выдох при лёгком откате таза назад.',
          commonMistake: 'Резкое проваливание тазом вниз через боль в коленях или паху.',
          easierTip: 'Подложи под оба колена мягкие полотенца или сложенный вдвое коврик.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchCalfWall:
        return ExerciseGuide(
          startPosition:
              'Встань лицом к стене (или в широкий шаг-выпад), упрись ладонями на уровне плеч.',
          steps: const [
            'Отставь одну ногу назад прямой, плотно ПРИЖАВ заднюю пятку к полу, носки смотрят строго вперёд.',
            'Согни переднее колено и плавно подай таз вперёд до приятного натяжения икроножной мышцы.',
            'Для мобилити голеностопа мягко тяни переднее колено вперёд над носком, не отрывая переднюю пятку.',
            'Удерживай вытяжение без пружинящих рывков и поменяй ногу.',
          ],
          breathing: 'Спокойное ровное дыхание.',
          commonMistake: 'Отрыв задней пятки от пола и разворот стопы в сторону.',
          easierTip: 'Уменьши длину шага, чтобы пятка уверенно оставалась на полу.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchMalasana:
        return ExerciseGuide(
          startPosition:
              'Поставь стопы чуть шире плеч, носки развёрнуты примерно на 30° наружу.',
          steps: const [
            'Плавно опустись в максимально глубокий присед, опуская таз между пяток.',
            'Соедини ладони перед грудью в Намасте и мягко упрись локтями во внутреннюю сторону коленей.',
            'Раскрывай колени наружу, одновременно вытягивая макушку вверх и расправляя грудь.',
            'Держи обе пятки на полу (или подложи под пятки свёрнутый коврик).',
          ],
          breathing: 'Глубокое дыхание в живот и тазовое дно.',
          commonMistake: 'Завал коленей внутрь и сильная сутулость спины.',
          easierTip: 'Подложи под пятки свёрнутый край коврика или держись спереди за опору.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretch9090Hips:
        return ExerciseGuide(
          startPosition:
              'Сядь на коврик, стопы шире плеч перед собой, колени согнуты под 90°, руками можно слегка страховаться сзади.',
          steps: const [
            'Опусти оба колена вправо на пол — передняя и задняя ноги образуют два угла по 90°.',
            'Сделай плавный вдох, расправь грудь и подними колени через центр.',
            'На выдохе мягко перекати оба колена влево в зеркальное положение 90°/90°.',
            'Старайся оставлять пятки примерно на месте — вращение идёт глубоко в тазобедренных суставах!',
          ],
          breathing: 'Вдох при переходе через центр, выдох при опускании коленей.',
          commonMistake: 'Сильный завал корпуса назад на прямые руки.',
          easierTip: 'Опирайся на ладони за спиной, пока подвижность бёдер не позволит делать перекат без рук.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchScorpionProne:
        return ExerciseGuide(
          startPosition:
              'Ляг на живот на коврик, разведи обе руки строго в стороны на уровне плеч (буква «Т»).',
          steps: const [
            'Согни правую ногу в колене и мягко подними бедро от пола.',
            'На выдохе плавно закинь правую стопу по дуге за спину в сторону левой вытянутой руки.',
            'Удерживай левое плечо прижатым к коврику — раскроется грудная мышца и передняя линия бедра.',
            'Плавно вернись на живот и повтори на другую сторону.',
          ],
          breathing: 'Медленный выдох в момент скручивания, вдох при возврате.',
          commonMistake: 'Резкий замах ногой, вызывающий дискомфорт в пояснице.',
          easierTip: 'Не стремись коснуться стопой пола — достаточно мягкого комфортного поворота таза.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchFoamRoller:
        return ExerciseGuide(
          startPosition:
              'Положи массажный ролл поперёк коврика под грудной отдел (уровень лопаток), согни колени, руки поддерживают затылок.',
          steps: const [
            'Приподними таз от пола и медленно прокатывай верхнюю часть спины от середины спины до верха лопаток.',
            'Избегай прокатки прямо по пояснице и шее — работай только по крупным мышцам!',
            'Найдя напряжённую точку, задержись на ней на 10–15 секунд и сделай 2 глубоких выдоха.',
            'Так же можно мягко прокатать икры, ягодицы и бёдра в медленном темпе.',
          ],
          breathing: 'Глубокое спокойное дыхание — не задерживай воздух на триггерных точках!',
          commonMistake: 'Слишком быстрая прокатка и катание по голой пояснице.',
          easierTip: 'Оставь таз на полу, чтобы снизить давление веса тела на ролл.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.stretchHappyBaby:
        return ExerciseGuide(
          startPosition:
              'Ляг на спину на коврик, поясница и затылок мягко прижаты к полу.',
          steps: const [
            'Подтяни колени к груди и разведи их широко к подмышкам.',
            'Направь подошвы стоп вверх к потолку (голени вертикальны) и возьмись ладонями за внешние края стоп или щиколотки.',
            'Мягко тяни колени вниз к полу, стараясь не отрывать крестец от коврика.',
            'Сделай несколько нежных покачиваний влево-вправо для полного расслабления.',
          ],
          breathing: 'Медленное глубокое дыхание животом.',
          commonMistake: 'Задирание плеч и отрыв головы от коврика.',
          easierTip: 'Держись руками за заднюю поверхность бёдер или голени вместо стоп.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaMountainPose:
        return ExerciseGuide(
          startPosition:
              'Встань прямо на коврике: большие пальцы стоп рядом (или стопы на ширине таза), вес равномерно распределён на 3 точки стопы.',
          steps: const [
            'Подтяни коленные чашечки, мягко втяни низ живота и направь копчик вниз.',
            'Проверни плечи назад и опусти их вниз от ушей, ладони слегка раскрыты вперёд.',
            'Тянись макушкой строго вверх, ощущая устойчивость и силу, как гора.',
            'Сделай 5–6 глубоких осознанных циклов дыхания.',
          ],
          breathing: 'Ровное глубокое дыхание через нос (Уджайи или естественный ритм).',
          commonMistake: 'Переразгибание поясницы и зажатые плечи.',
          easierTip: 'Поставь стопы на ширину таза для максимальной устойчивости.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaForwardFold:
        return ExerciseGuide(
          startPosition:
              'Встань ровно в Позе Горы, стопы на ширине таза, сделай глубокий вдох.',
          steps: const [
            'На выдохе сложись в тазобедренных суставах, уводя живот мягко к передней поверхности бёдер.',
            'Позволь голове, шее и плечам полностью стечь вниз под силой тяжести.',
            'Поставь ладони на коврик, голени или обхвати противоположные локти.',
            'С каждым выдохом расслабляй заднюю поверхность ног без резких рывков.',
          ],
          breathing: 'Вдох — удлинение спины, выдох — глубокое расслабление в наклоне.',
          commonMistake: 'Попытка дотянуться до пола круглой спиной при жёстко заблокированных коленях.',
          easierTip: 'Слегка согни колени — пусть живот свободно ляжет на бёдра!',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaCrowPose:
        return ExerciseGuide(
          startPosition:
              'Сядь на корточки (Маласана), поставь ладони плотно на коврик на ширине плеч, пальцы широко расставлены.',
          steps: const [
            'Подними таз выше, слегка согни локти назад и плотно упри колени в заднюю часть плеч (трицепсы).',
            'Направь взгляд ВПЕРЁД на 30–40 см перед ладонями (никогда не смотри строго вниз под себя!).',
            'Медленно перенеси вес тела вперёд на руки, пока стопы сами не станут лёгкими.',
            'Подними сначала одну, затем обе стопы от пола, подтягивая пятки к ягодицам и сжимая пресс!',
          ],
          breathing: 'Ровное сосредоточенное дыхание — не замирай!',
          commonMistake: 'Взгляд вниз на стопы (мгновенно тянет лицом вперёд) и прыжок вместо плавного переноса веса.',
          easierTip: 'Положи перед собой подушку для уверенности и сначала отрывай по одной стопе по очереди.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaCamelPose:
        return ExerciseGuide(
          startPosition:
              'Встань на колени на коврик (колени на ширине таза, пальцы ног можно подвернуть для более высоких пяток).',
          steps: const [
            'Положи ладони на поясницу пальцами вниз, напряги ягодицы и подай таз вперёд — бёдра остаются вертикальными!',
            'На вдохе вытяни грудную клетку высоко вверх к потолку, сводя лопатки.',
            'Если пояснице комфортно, поочерёдно опусти ладони на пятки, продолжая толкать грудь вверх.',
            'Выходи плавно: сначала верни ладони на поясницу, затем аккуратно подними корпус и отдохни в Позе ребёнка.',
          ],
          breathing: 'Глубокие мягкие вдохи в раскрытую грудную клетку.',
          commonMistake: 'Заваливание таза назад за колени и резкий залом в пояснице.',
          easierTip: 'Оставь ладони на пояснице (полуверблюд) — это абсолютно безопасно и эффективно.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaBowPose:
        return ExerciseGuide(
          startPosition:
              'Ляг на живот на коврик, согни оба колена и направь пятки к ягодицам.',
          steps: const [
            'Протяни руки назад и крепко обхвати обе щиколотки снаружи.',
            'Сведи колени не шире ширины таза, вдохни и расправь плечи.',
            'На выдохе начни мощно толкать стопы НАЗАД и ВВЕРХ — ноги сами поднимут грудь и бёдра от коврика!',
            'Удерживай форму натянутого лука 3–5 спокойных вдохов, затем мягко опустись на живот.',
          ],
          breathing: 'Ровное дыхание животом — тело может мягко покачиваться на вдохе и выдохе.',
          commonMistake: 'Разведение коленей слишком широко в стороны и напряжение шеи.',
          easierTip: 'Поднимай только грудь и голени на минимальную высоту или используй ремень вокруг стоп.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaDancerPose:
        return ExerciseGuide(
          startPosition:
              'Встань прямо в Позе Горы, перенеси вес на левую опорную ногу, сфокусируй взгляд на неподвижной точке.',
          steps: const [
            'Согни правую ногу назад и захвати правой рукой стопу или щиколотку изнутри.',
            'Вытяни левую руку красиво вперёд и вверх для баланса.',
            'Начни активно толкать правую стопу НАЗАД и ВВЕРХ в ладонь, одновременно мягко наклоняя грудь вперёд.',
            'Держи таз закрытым (смотрит вперёд) и спокойно дыши, затем смени сторону.',
          ],
          breathing: 'Спокойное ровное дыхание удерживает баланс.',
          commonMistake: 'Сильный разворот таза в сторону и задержка дыхания.',
          easierTip: 'Держись передней рукой за стену, пока отрабатываешь прогиб и баланс.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.cardioRowingMachine:
        return ExerciseGuide(
          startPosition:
              'Сядь на гребной тренажёр Concept2, зафиксируй стопы в ремнях, возьми рукоять прямым хватом на ширине плеч.',
          steps: const [
            'Захват: голени почти вертикальны, корпус слегка наклонён вперёд с прямой спиной, руки вытянуты.',
            'Толчок (60% силы): мощно разогни НОГИ, держа руки прямыми и спину жёсткой.',
            'Доводка: слегка отклони корпус назад и быстро притяни рукоять к нижним рёбрам, сводя лопатки.',
            'Возврат строго в обратном порядке: сначала выпрями руки → наклони корпус → и только потом сгибай колени!',
          ],
          breathing: 'Мощный выдох на фазе гребка, спокойный вдох на откате вперёд.',
          commonMistake: 'Сгибание рук раньше ног и сгибание коленей раньше, чем руки прошли над ними.',
          easierTip: 'Начни с комфортного темпа 20–24 гребка в минуту, оттачивая ритм «Ноги → Корпус → Руки».',
          verifiedGifAsset: gif,
        );

      case Motion3DType.cardioAirBike:
        return ExerciseGuide(
          startPosition:
              'Настрой сиденье Assault AirBike так, чтобы в нижней точке педали колено оставалось чуть согнутым, возьмись за рукоятки.',
          steps: const [
            'Включай одновременно мощное педалирование ногами и активный жим/тягу рукояток руками.',
            'Держи корпус стабильным, не раскачивая плечами из стороны в сторону.',
            'На интервале спринта равномерно распределяй усилие между верхом и низом — это сбережёт ноги!',
            'На фазе восстановления крути педали плавно, выравнивая дыхание.',
          ],
          breathing: 'Мощное ритмичное дыхание без задержек.',
          commonMistake: 'Работа только ногами или слишком низкое сиденье.',
          easierTip: 'Держи ровный аэробный каденс 50–60 RPM вместо максимального спурта с первых секунд.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.cardioSkaterHops:
        return ExerciseGuide(
          startPosition:
              'Встань в лёгкий полуприсед, вес на правой ноге, корпус слегка наклонён вперёд, спина ровная.',
          steps: const [
            'Мощно оттолкнись вбок и мягко приземлись на левую ногу, амортизируя коленом.',
            'Правую ногу одновременно заведи по диагонали назад (не касаясь пола или с лёгким касанием носком).',
            'Руки активно работают в противоход, как у конькобежца, усиливая толчок и баланс.',
            'Без паузы оттолкнись обратно вправо — держи высокий темп и стабильное колено!',
          ],
          breathing: 'Ритмичный короткий выдох на каждом прыжке.',
          commonMistake: 'Завал опорного колена внутрь при приземлении.',
          easierTip: 'Делай широкие энергичные шаги в сторону вместо прыжков — суставы скажут спасибо.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.strengthCalfRaise:
        return ExerciseGuide(
          startPosition:
              'Встань ровно, стопы на ширине таза (можно на краю ступеньки или блина для большей амплитуды).',
          steps: const [
            'Мощно поднимись максимально высоко на подушечки стоп, выжимая икры до жжения.',
            'Сделай чёткую фиксацию-паузу на 1 секунду в верхней точке.',
            'Медленно и подконтрольно опусти пятки вниз (2–3 секунды).',
            'Не раскачивай корпус — работа идёт строго в голеностопном суставе!',
          ],
          breathing: 'Выдох на подъёме на носки, вдох при плавном опускании.',
          commonMistake: 'Быстрые «пружинящие» отскоки без паузы наверху.',
          easierTip: 'Слегка придерживайся рукой за стену для идеального баланса.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.strengthLatPulldown:
        return ExerciseGuide(
          startPosition:
              'Сядь на тренажёр, плотно зафиксируй бёдра под валиками, возьми рукоять широким хватом сверху, грудь раскрыта.',
          steps: const [
            'Начни движение не руками, а опусканием плеч и лопаток вниз (инициация спиной!).',
            'Плавно потяни перекладину к верху груди (ключицам), направляя локти строго вниз.',
            'В нижней точке сожми широчайшие мышцы спины и сделай короткую паузу.',
            'Подконтрольно отпусти рукоять вверх до полного растяжения широчайших, не округляя спину.',
          ],
          breathing: 'Мощный выдох на тяге к груди, вдох при возврате вверх.',
          commonMistake: 'Сильное отклонение корпуса назад почти горизонтально и рывки инерцией.',
          easierTip: 'Уменьши вес на блоке и сфокусируйся на чётком сведении лопаток.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.medBallChestPass:
        return ExerciseGuide(
          startPosition:
              'Встань в устойчивую атлетическую стойку лицом к стене (2–3 метра), держи медбол двумя руками плотно у груди.',
          steps: const [
            'Слегка подсядь на ногах и заряди корпус, локти направлены вниз-в стороны.',
            'Сделай взрывной шаг вперёд и выброси медбол строго от груди в стену, полностью выпрямляя руки.',
            'Вложи в толчок импульс ног, бедра и грудных мышц — имитация взрывного удара!',
            'Мягко поймай отскок с амортизацией рук и сразу переходи в следующий бросок.',
          ],
          breathing: 'Резкий взрывной выдох в момент броска.',
          commonMistake: 'Бросок только руками без включения ног и корпуса.',
          easierTip: 'Возьми более лёгкий медбол (3–4 кг) и сфокусируйся на скорости выпуска.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.mmaGroundAndPound:
        return ExerciseGuide(
          startPosition:
              'Плотная верхняя позиция в маунте над партнёром/мешком: бёдра сжимают корпус, таз тяжёлый, баланс устойчивый.',
          steps: const [
            'Держи широкую базу коленями и стопами, чтобы не потерять равновесие при ударе.',
            'Наноси короткие жёсткие удары сверху вниз поочерёдно, вкручивая плечо и вес корпуса.',
            'Свободная рука контролирует линию защиты и готова мгновенно поставить опору (пост) при мосте соперника.',
            'Не заваливайся головой слишком далеко вперёд — сохраняй вертикальную осанку и обзор!',
          ],
          breathing: 'Короткие резкие выдохи на каждый удар («тсс-ха!»).',
          commonMistake: 'Высокий центр тяжести и широкие медленные замахи, ведущие к перевороту.',
          easierTip: 'Работай по напольному мешку или подушке сериями по 4 коротких удара + пауза на баланс.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.yogaCatCow:
      case Motion3DType.yogaChildCobra:
      case Motion3DType.yogaDownDog:
      case Motion3DType.yogaWarriorTree:
      case Motion3DType.seatedStretchSplit:
      case Motion3DType.standingStretch:
        return ExerciseGuide(
          startPosition:
              'Расположись устойчиво на коврике, расправь плечи, убери зажим из шеи и челюсти.',
          steps: const [
            'Плавно войди в асану/растяжку до приятного тянущего ощущения (6 из 10 — никакой резкой боли!).',
            'Вытяни позвоночник в длину, не сутуля грудной отдел.',
            'С каждым длинным выдохом мягко углубляй положение на пару миллиметров.',
            'Плавно и аккуратно выйди из позы без резких рывков.',
          ],
          breathing: 'Медленный глубокий вдох носом (4 сек) → длинный расслабляющий выдох (6 сек).',
          commonMistake:
              'Пружинящие рывки через боль и задержка дыхания.',
          easierTip:
              'Слегка согни колени или используй полотенце/ремень — гибкость придёт мягко и безопасно.',
          verifiedGifAsset: gif,
        );

      case Motion3DType.breathingLotus:
        return ExerciseGuide(
          startPosition:
              'Сядь удобно со скрещёнными ногами (или на стул) с прямой спиной, ладони расслабленно лежат на коленях.',
          steps: const [
            'Прикрой глаза и полностью расслабь плечи, лоб и челюсть.',
            'Сделай плавный глубокий вдох носом на 4 счёта, надувая сначала живот, затем грудь.',
            'Сделай комфортную короткую паузу на вершине вдоха.',
            'Медленно и полностью выдохни на 6–8 счётов, отпуская всё напряжение из тела.',
          ],
          breathing: 'Вдох 4 сек → мягкая пауза → длинный выдох 6–8 сек.',
          commonMistake:
              'Поверхностное дыхание только плечами и спешка на выдохе.',
          easierTip:
              'Если кружится голова — просто дыши в своём естественном комфортном ритме.',
          verifiedGifAsset: gif,
        );
    }
  }
}
