import 'package:flutter/material.dart';

import '../models/cycle_models.dart';
import '../services/cycle_calculator.dart';

class WellnessTip {
  const WellnessTip({
    required this.title,
    required this.body,
    required this.tag,
    required this.icon,
  });

  final String title;
  final String body;
  final String tag;
  final IconData icon;
}

enum GuideCategory {
  relief('Alivio', Icons.healing_rounded),
  nutrition('Alimentación', Icons.restaurant_rounded),
  energy('Energía', Icons.bolt_rounded),
  phases('Fases', Icons.autorenew_rounded),
  myths('Mitos', Icons.lightbulb_outline_rounded);

  const GuideCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

class GuideArticle {
  const GuideArticle({
    required this.id,
    required this.category,
    required this.title,
    required this.readTime,
    required this.summary,
    required this.paragraphs,
  });

  final String id;
  final GuideCategory category;
  final String title;
  final String readTime;
  final String summary;
  final List<String> paragraphs;
}

class RecommendationsEngine {
  RecommendationsEngine._();

  static int _dailySeed(DateTime date) {
    final normalized = DateUtilsEs.dateOnly(date);
    final startOfYear = DateTime(normalized.year, 1, 1);
    final dayOfYear = normalized.difference(startOfYear).inDays;
    return normalized.year * 366 + dayOfYear;
  }

  static WellnessTip _pickVariant(
    List<WellnessTip> list,
    int seed, {
    int salt = 0,
  }) {
    final index = (seed + salt).abs() % list.length;
    return list[index];
  }

  /// Devuelve el único consejo más relevante para la tarjeta "Tu consejo de hoy"
  /// en la pantalla Hoy siguiendo la prioridad:
  /// 1. Síntomas (o irritabilidad/ansiedad) registrados hoy
  /// 2. Retraso menstrual
  /// 3. Fase actual del ciclo
  /// 4. Estado vacío (sin ciclos registrados aún)
  static WellnessTip buildHeroTip({
    required CyclePredictionSnapshot snapshot,
    required DailyLog? todayLog,
    DateTime? referenceDate,
  }) {
    final feed = buildTodayFeed(
      snapshot: snapshot,
      todayLog: todayLog,
      referenceDate: referenceDate,
    );
    return feed.first;
  }

  /// Devuelve entre 2 y 3 consejos personalizados para el bloque "Para ti hoy"
  /// en la pestaña Consejos, rotando de forma estable cada día del año.
  static List<WellnessTip> buildTodayFeed({
    required CyclePredictionSnapshot snapshot,
    required DailyLog? todayLog,
    DateTime? referenceDate,
  }) {
    final seed = _dailySeed(referenceDate ?? DateTime.now());
    final results = <WellnessTip>[];
    final isLate = snapshot.hasCycleData &&
        !snapshot.isPeriodToday &&
        snapshot.daysUntilNextPeriod < 0;

    // 1. Prioridad máxima: síntomas físicos registrados hoy (hasta 2 consejos)
    if (todayLog != null && todayLog.symptoms.isNotEmpty) {
      final symptoms = todayLog.symptoms;
      for (int i = 0; i < symptoms.length && results.length < 2; i++) {
        final variants = _symptomTips[symptoms[i]];
        if (variants != null && variants.isNotEmpty) {
          results.add(_pickVariant(variants, seed, salt: i * 3));
        }
      }
    }

    // Estado de ánimo sensible/irritable/ansioso si hay espacio
    if (todayLog?.mood != null && results.length < 2) {
      final moodVariants = _moodTips[todayLog!.mood!];
      if (moodVariants != null && moodVariants.isNotEmpty) {
        results.add(_pickVariant(moodVariants, seed, salt: 7));
      }
    }

    // 2. Retraso menstrual (causas comunes y calma)
    if (isLate && results.length < 3) {
      results.add(_pickVariant(_latePeriodTips, seed, salt: 11));
    }

    // 3. Fase actual del ciclo (si ya tiene datos)
    if (snapshot.hasCycleData) {
      final phaseList = _phaseTips[snapshot.currentPhase] ?? _emptyStateTips;
      if (results.length < 3) {
        results.add(_pickVariant(phaseList, seed, salt: 0));
      }
      // Si no había síntomas ni retraso, añadimos una segunda variante distinta de su fase
      if (results.length < 2 && phaseList.length > 1) {
        results.add(_pickVariant(phaseList, seed, salt: 2));
      }
    } else {
      // 4. Estado vacío (sin ciclos registrados todavía)
      if (results.length < 2) {
        results.add(_pickVariant(_emptyStateTips, seed, salt: 0));
      }
      if (results.length < 2 && _emptyStateTips.length > 1) {
        results.add(_pickVariant(_emptyStateTips, seed, salt: 2));
      }
    }

    return results.take(3).toList();
  }

  // ---------------------------------------------------------------------------
  // 1. VARIANTES POR FASE DEL CICLO (6 variantes por cada fase)
  // ---------------------------------------------------------------------------
  static const Map<CyclePhase, List<WellnessTip>> _phaseTips = {
    CyclePhase.menstrual: [
      WellnessTip(
        title: 'Platos templados y hierro bien acompañado',
        body:
            'Durante la regla sientan genial las comidas calentitas. Combina lentejas, espinacas o huevo con un poco de vitamina C (naranja, kiwi o pimiento) para aprovechar mejor el hierro.',
        tag: 'Alimentación · Fase menstrual',
        icon: Icons.soup_kitchen_outlined,
      ),
      WellnessTip(
        title: 'Movimiento suave sin exigirte de más',
        body:
            'Un paseo tranquilo de 20 minutos o unos estiramientos suaves de cadera y espalda ayudan a soltar tensión sin agotar tu energía de hoy.',
        tag: 'Movimiento · Fase menstrual',
        icon: Icons.self_improvement_rounded,
      ),
      WellnessTip(
        title: 'Permítete bajar una marcha hoy',
        body:
            'Es completamente normal notar menos batería en los primeros días del sangrado. Si puedes, adelanta tu hora de descanso y guarda las tareas más pesadas para dentro de unos días.',
        tag: 'Energía · Fase menstrual',
        icon: Icons.battery_3_bar_rounded,
      ),
      WellnessTip(
        title: 'Calor suave e infusiones reconfortantes',
        body:
            'Una infusión de manzanilla, jengibre o rooibos y ropa cómoda que no apriete el abdomen hacen el día mucho más llevadero.',
        tag: 'Autocuidado · Fase menstrual',
        icon: Icons.local_cafe_outlined,
      ),
      WellnessTip(
        title: 'Hidratación constante a pequeños sorbos',
        body:
            'Beber agua templada o caldos suaves a lo largo del día compensa la pérdida de líquidos y reduce la sensación de pesadez.',
        tag: 'Bienestar · Fase menstrual',
        icon: Icons.water_drop_outlined,
      ),
      WellnessTip(
        title: 'Escucha tu ritmo sin compararte',
        body:
            'Cada ciclo tiene días distintos. Anotar brevemente cómo te sientes hoy te ayudará a reconocer qué rutinas te sientan mejor el próximo mes.',
        tag: 'Autoconocimiento · Fase menstrual',
        icon: Icons.spa_outlined,
      ),
    ],
    CyclePhase.follicular: [
      WellnessTip(
        title: 'Aprovecha el repunte progresivo de energía',
        body:
            'A medida que suben los estrógenos suele mejorar la claridad mental. Es un gran momento para retomar proyectos, estudiar o probar una rutina nueva.',
        tag: 'Energía · Fase folicular',
        icon: Icons.wb_sunny_outlined,
      ),
      WellnessTip(
        title: 'Buen momento para entrenar fuerza o cardio',
        body:
            'Tu cuerpo suele responder muy bien al movimiento activo en esta etapa. Puedes subir un poco el ritmo con caminatas enérgicas, fuerza o bici.',
        tag: 'Movimiento · Fase folicular',
        icon: Icons.fitness_center_rounded,
      ),
      WellnessTip(
        title: 'Frescura, color y probióticos en el plato',
        body:
            'Verduras crujientes, fruta fresca, proteínas ligeras y fermentados como yogur natural o kéfir acompañan de maravilla tu metabolismo en estos días.',
        tag: 'Alimentación · Fase folicular',
        icon: Icons.eco_outlined,
      ),
      WellnessTip(
        title: 'Planifica la semana con ligereza',
        body:
            'Sueles sentir más iniciativa y facilidad para organizarte. Dejar preparadas un par de comidas o rutinas te ahorrará esfuerzo en la recta final del ciclo.',
        tag: 'Autocuidado · Fase folicular',
        icon: Icons.event_available_rounded,
      ),
      WellnessTip(
        title: 'Luz natural por la mañana',
        body:
            'Recibir 10–15 minutos de luz solar al empezar el día refuerza tu reloj interno y potencia ese extra de vitalidad propia de la fase folicular.',
        tag: 'Hábitos · Fase folicular',
        icon: Icons.light_mode_outlined,
      ),
      WellnessTip(
        title: 'Semillas y grasas saludables',
        body:
            'Añadir un puñado de nueces, semillas de calabaza o aguacate a tus ensaladas aporta energía sostenida y nutrientes clave para tu ciclo.',
        tag: 'Alimentación · Fase folicular',
        icon: Icons.restaurant_outlined,
      ),
    ],
    CyclePhase.ovulation: [
      WellnessTip(
        title: 'Pico natural de vitalidad y agilidad',
        body:
            'En torno a la ovulación muchas mujeres notan su punto más alto de energía y ganas de socializar. Disfrútalo en actividades que te motiven.',
        tag: 'Energía · Ovulación',
        icon: Icons.auto_awesome_rounded,
      ),
      WellnessTip(
        title: 'Antioxidantes y fibra vegetal',
        body:
            'Frutos rojos, brócoli, hojas verdes y buena hidratación acompañan el equilibrio natural de tu cuerpo durante la mitad del ciclo.',
        tag: 'Alimentación · Ovulación',
        icon: Icons.local_florist_outlined,
      ),
      WellnessTip(
        title: 'Calienta bien si entrenas con intensidad',
        body:
            'Si hoy te apetece una sesión más exigente, dedica 5 minutos extra a movilidad articular y estiramiento progresivo para cuidar tus articulaciones.',
        tag: 'Movimiento · Ovulación',
        icon: Icons.directions_run_rounded,
      ),
      WellnessTip(
        title: 'Observa las señales sutiles de tu cuerpo',
        body:
            'Algunas mujeres notan una ligera molestia pasajera en un lado del bajo vientre o cambios en el flujo cervical. Registrarlos afina tu autoconocimiento.',
        tag: 'Autoconocimiento · Ovulación',
        icon: Icons.visibility_outlined,
      ),
      WellnessTip(
        title: 'Hidrátate un poco más de lo habitual',
        body:
            'Llevar una botella de agua a mano durante estos días activos mantiene tu concentración alta y previene el cansancio de última hora.',
        tag: 'Bienestar · Ovulación',
        icon: Icons.water_drop_outlined,
      ),
      WellnessTip(
        title: 'Comparte tiempo de calidad',
        body:
            'Suele ser una etapa excelente para conversaciones importantes, quedar con amistades o disfrutar de actividades al aire libre.',
        tag: 'Autocuidado · Ovulación',
        icon: Icons.favorite_border_rounded,
      ),
    ],
    CyclePhase.luteal: [
      WellnessTip(
        title: 'Carbohidratos complejos para energía estable',
        body:
            'En la fase lútea tu cuerpo gasta un poco más en reposo. Avena, boniato, arroz integral o fruta con frutos secos ayudan a evitar bajones bruscos.',
        tag: 'Alimentación · Fase lútea',
        icon: Icons.rice_bowl_outlined,
      ),
      WellnessTip(
        title: 'Cuida tu descanso nocturno',
        body:
            'La progesterona eleva ligeramente tu temperatura corporal. Ventilar el dormitorio y bajar pantallas 30 minutos antes de dormir marca la diferencia.',
        tag: 'Descanso · Fase lútea',
        icon: Icons.bedtime_outlined,
      ),
      WellnessTip(
        title: 'Ejercicio constante pero amable',
        body:
            'Pilates, natación, yoga o fuerza con cargas moderadas te ayudan a liberar endorfinas y reducir la sensación de pesadez premenstrual.',
        tag: 'Movimiento · Fase lútea',
        icon: Icons.pool_rounded,
      ),
      WellnessTip(
        title: 'Alimentos ricos en magnesio y potasio',
        body:
            'Plátano, espinacas, legumbres, almendras o un par de onzas de chocolate negro (+75%) son grandes aliados en los días previos a la regla.',
        tag: 'Alimentación · Fase lútea',
        icon: Icons.eco_outlined,
      ),
      WellnessTip(
        title: 'Modera sal ultraprocesada y cafeína',
        body:
            'Reducir un poco los snacks muy salados y evitar el café a última hora de la tarde ayuda a aliviar la hinchazón y mejora la calidad del sueño.',
        tag: 'Bienestar · Fase lútea',
        icon: Icons.no_drinks_outlined,
      ),
      WellnessTip(
        title: 'Paciencia y autocuidado emocional',
        body:
            'Si te notas algo más sensible o con menos paciencia, no te juzgues: reserva 15 minutos al día para algo tranquilo que te reconforte.',
        tag: 'Autocuidado · Fase lútea',
        icon: Icons.spa_outlined,
      ),
    ],
  };

  // ---------------------------------------------------------------------------
  // 2. VARIANTES POR SÍNTOMA REGISTRADO HOY (5 variantes por síntoma)
  // ---------------------------------------------------------------------------
  static const Map<SymptomType, List<WellnessTip>> _symptomTips = {
    SymptomType.cramps: [
      WellnessTip(
        title: 'Calor local para relajar el bajo vientre',
        body:
            'Aplicar una bolsa de agua caliente o saco de semillas templado durante 15–20 minutos ayuda a relajar la musculatura uterina y suavizar los cólicos.',
        tag: 'Alivio de hoy · Cólicos',
        icon: Icons.local_fire_department_outlined,
      ),
      WellnessTip(
        title: 'Infusión templada de jengibre o manzanilla',
        body:
            'Tomar una infusión calentita a pequeños sorbos reconforta desde dentro y ayuda a disminuir la tensión abdominal.',
        tag: 'Alivio de hoy · Cólicos',
        icon: Icons.local_cafe_outlined,
      ),
      WellnessTip(
        title: 'Respiración lenta con rodillas flexionadas',
        body:
            'Túmbate unos minutos con un cojín bajo las rodillas e inhala despacio llevando el aire al abdomen: soltar la postura alivia la presión pélvica.',
        tag: 'Alivio de hoy · Cólicos',
        icon: Icons.self_improvement_rounded,
      ),
      WellnessTip(
        title: 'Masaje circular suave en el abdomen',
        body:
            'Un masaje ligero en el sentido de las agujas del reloj con tu crema habitual o aceite templado favorece la circulación local.',
        tag: 'Alivio de hoy · Cólicos',
        icon: Icons.spa_outlined,
      ),
      WellnessTip(
        title: 'Evita ropa ajustada en la cintura hoy',
        body:
            'Elegir prendas holgadas y caminar unos minutos a paso suave libera endorfinas que atenúan las molestias menstruales.',
        tag: 'Alivio de hoy · Cólicos',
        icon: Icons.checkroom_outlined,
      ),
    ],
    SymptomType.headache: [
      WellnessTip(
        title: 'Hidrátate y baja el brillo de las pantallas',
        body:
            'Bebe un vaso grande de agua, reduce la luz intensa durante 15 minutos y descansa la vista lejos del móvil o el ordenador.',
        tag: 'Alivio de hoy · Dolor de cabeza',
        icon: Icons.visibility_off_outlined,
      ),
      WellnessTip(
        title: 'Compresa fresca en frente o nuca',
        body:
            'Aplicar un paño fresco y húmedo en las sienes o la base del cuello en una habitación ventilada suele dar un alivio rápido.',
        tag: 'Alivio de hoy · Dolor de cabeza',
        icon: Icons.ac_unit_rounded,
      ),
      WellnessTip(
        title: 'No te saltes comidas hoy',
        body:
            'Las bajadas de azúcar pueden empeorar el dolor de cabeza hormonal. Haz comidas sencillas y regulares con algo de proteína.',
        tag: 'Alivio de hoy · Dolor de cabeza',
        icon: Icons.restaurant_outlined,
      ),
      WellnessTip(
        title: 'Suelta hombros y mandíbula',
        body:
            'A veces acumulamos tensión sin darnos cuenta: relaja los hombros hacia abajo, abre ligeramente la mandíbula y haz tres respiraciones profundas.',
        tag: 'Alivio de hoy · Dolor de cabeza',
        icon: Icons.self_improvement_rounded,
      ),
      WellnessTip(
        title: 'Pausa breve en silencio',
        body:
            'Cinco minutos con los ojos cerrados en un lugar tranquilo ayudan a calmar el sistema nervioso y reducir la sobrecarga sensorial.',
        tag: 'Alivio de hoy · Dolor de cabeza',
        icon: Icons.nights_stay_outlined,
      ),
    ],
    SymptomType.bloating: [
      WellnessTip(
        title: 'Infusión de hinojo o menta tras comer',
        body:
            'El hinojo, la menta o la manzanilla facilitan la digestión y ayudan a que la sensación de hinchazón baje progresivamente.',
        tag: 'Alivio de hoy · Hinchazón',
        icon: Icons.air_rounded,
      ),
      WellnessTip(
        title: 'Bebe más agua y reduce el exceso de sal',
        body:
            'Aunque suene contradictorio, beber agua suficiente le indica a tu cuerpo que no necesita retener líquidos extra.',
        tag: 'Alivio de hoy · Hinchazón',
        icon: Icons.water_drop_outlined,
      ),
      WellnessTip(
        title: 'Un paseo suave de 15 minutos',
        body:
            'Caminar sin prisa después de comer activa el tránsito intestinal y aligera la sensación de pesadez abdominal.',
        tag: 'Alivio de hoy · Hinchazón',
        icon: Icons.directions_walk_rounded,
      ),
      WellnessTip(
        title: 'Prioriza alimentos ricos en potasio',
        body:
            'Plátano, aguacate, calabacín o pepino ayudan a equilibrar el sodio de forma natural y sentirte más ligera.',
        tag: 'Alivio de hoy · Hinchazón',
        icon: Icons.eco_outlined,
      ),
      WellnessTip(
        title: 'Evita bebidas con gas hoy',
        body:
            'Cambiar los refrescos con gas por agua natural o infusiones templadas reduce la acumulación de aire y las molestias.',
        tag: 'Alivio de hoy · Hinchazón',
        icon: Icons.local_drink_outlined,
      ),
    ],
    SymptomType.fatigue: [
      WellnessTip(
        title: 'Escucha el cansancio sin culpa',
        body:
            'Hoy no hace falta rendir al 100%. Elige 2 tareas prioritarias y date permiso para posponer lo que no sea urgente.',
        tag: 'Alivio de hoy · Fatiga',
        icon: Icons.battery_charging_full_rounded,
      ),
      WellnessTip(
        title: 'Adelanta tu hora de dormir 30 minutos',
        body:
            'Un poco de sueño extra suele ser el mejor recuperador cuando el cuerpo está haciendo un esfuerzo hormonal adicional.',
        tag: 'Alivio de hoy · Fatiga',
        icon: Icons.bedtime_outlined,
      ),
      WellnessTip(
        title: 'Merienda equilibrada en lugar de azúcar rápido',
        body:
            'Combinar fruta con un puñado de frutos secos o yogur evita el subidón y bajón brusco de energía a media tarde.',
        tag: 'Alivio de hoy · Fatiga',
        icon: Icons.restaurant_outlined,
      ),
      WellnessTip(
        title: 'Respira aire fresco unos minutos',
        body:
            'Salir brevemente a la calle o asomarte a la ventana para despejarte ayuda a activar la circulación sin agotarte.',
        tag: 'Alivio de hoy · Fatiga',
        icon: Icons.wb_sunny_outlined,
      ),
      WellnessTip(
        title: 'Hidratación y hierro en tu plato',
        body:
            'A veces el cansancio se intensifica por deshidratación leve. Acompaña tus comidas con agua y una buena fuente de proteína y hierro.',
        tag: 'Alivio de hoy · Fatiga',
        icon: Icons.soup_kitchen_outlined,
      ),
    ],
    SymptomType.acne: [
      WellnessTip(
        title: 'Limpieza suave sin exfoliantes agresivos',
        body:
            'Lava el rostro con un limpiador delicado mañana y noche sin frotar: irritar la piel suele prolongar los brotes hormonales.',
        tag: 'Cuidado de hoy · Acné',
        icon: Icons.spa_outlined,
      ),
      WellnessTip(
        title: 'Evita tocar los granitos',
        body:
            'Aunque cueste, dejar que la piel siga su proceso evita marcas y ayuda a que el brote desaparezca mucho antes.',
        tag: 'Cuidado de hoy · Acné',
        icon: Icons.face_retouching_natural_rounded,
      ),
      WellnessTip(
        title: 'Cambia la funda de almohada y limpia el móvil',
        body:
            'Pequeños gestos de higiene cotidiana reducen el roce con bacterias en las zonas donde suelen salir granitos hormonales.',
        tag: 'Cuidado de hoy · Acné',
        icon: Icons.cleaning_services_outlined,
      ),
      WellnessTip(
        title: 'Hidratación ligera y protector solar',
        body:
            'Incluso con granitos, tu piel necesita hidratación no comedogénica y protección solar para evitar manchas residuales.',
        tag: 'Cuidado de hoy · Acné',
        icon: Icons.wb_sunny_outlined,
      ),
      WellnessTip(
        title: 'Agua y verduras frescas hoy',
        body:
            'Moderar los ultraprocesados muy azucarados durante un par de días y beber agua suficiente acompaña bien a la piel sensible.',
        tag: 'Cuidado de hoy · Acné',
        icon: Icons.eco_outlined,
      ),
    ],
    SymptomType.backache: [
      WellnessTip(
        title: 'Postura del niño durante 2–3 minutos',
        body:
            'Apoya las rodillas en una esterilla o cama y estira suavemente los brazos hacia delante: descomprime la zona lumbar al instante.',
        tag: 'Alivio de hoy · Dolor lumbar',
        icon: Icons.self_improvement_rounded,
      ),
      WellnessTip(
        title: 'Calor seco en la espalda baja',
        body:
            'Aplicar calor suave en la zona lumbar durante 15 minutos ayuda a soltar la musculatura cargada.',
        tag: 'Alivio de hoy · Dolor lumbar',
        icon: Icons.local_fire_department_outlined,
      ),
      WellnessTip(
        title: 'Cambia de postura cada hora',
        body:
            'Si pasas mucho tiempo sentada, levántate un par de minutos, da unos pasos y haz círculos suaves con la pelvis.',
        tag: 'Alivio de hoy · Dolor lumbar',
        icon: Icons.accessibility_new_rounded,
      ),
      WellnessTip(
        title: 'Cojín entre las rodillas al dormir de lado',
        body:
            'Colocar una almohada pequeña entre las piernas al acostarte mantiene la cadera alineada y descansa la zona lumbar toda la noche.',
        tag: 'Alivio de hoy · Dolor lumbar',
        icon: Icons.bedtime_outlined,
      ),
      WellnessTip(
        title: 'Ducha templada sobre la espalda',
        body:
            'Dejar caer agua tibia unos minutos sobre la espalda baja antes de descansar ayuda a relajar la tensión acumulada.',
        tag: 'Alivio de hoy · Dolor lumbar',
        icon: Icons.shower_outlined,
      ),
    ],
    SymptomType.breastTenderness: [
      WellnessTip(
        title: 'Elige ropa interior suave sin aros',
        body:
            'Un sujetador cómodo y de sujeción amable evita roces y presiones molestas durante todo el día.',
        tag: 'Alivio de hoy · Sensibilidad mamaria',
        icon: Icons.checkroom_outlined,
      ),
      WellnessTip(
        title: 'Modera la cafeína un par de días',
        body:
            'Algunas mujeres notan menos sensibilidad mamaria cuando reducen temporalmente el café, el té negro o las bebidas energéticas.',
        tag: 'Alivio de hoy · Sensibilidad mamaria',
        icon: Icons.local_cafe_outlined,
      ),
      WellnessTip(
        title: 'Evita ejercicios de alto impacto hoy',
        body:
            'Si entrenas, cambia los saltos o la carrera intensa por caminata rápida, bicicleta estática o pilates.',
        tag: 'Alivio de hoy · Sensibilidad mamaria',
        icon: Icons.directions_walk_rounded,
      ),
      WellnessTip(
        title: 'Compresa templada o fresca según tu alivio',
        body:
            'Aplicar suavemente una toalla tibia o fresca unos minutos puede disminuir la sensación de tirantez.',
        tag: 'Alivio de hoy · Sensibilidad mamaria',
        icon: Icons.spa_outlined,
      ),
      WellnessTip(
        title: 'Reduce el exceso de sal hoy',
        body:
            'Menos retención de líquidos suele traducirse en menor sensación de pesadez y sensibilidad en el pecho.',
        tag: 'Alivio de hoy · Sensibilidad mamaria',
        icon: Icons.water_drop_outlined,
      ),
    ],
    SymptomType.cravings: [
      WellnessTip(
        title: 'Gestiona los antojos sin culpa',
        body:
            'Si te apetece algo dulce, acompáñalo de proteína o grasa saludable (por ejemplo, chocolate negro con yogur y nueces) para saciarte de verdad.',
        tag: 'Bienestar de hoy · Antojos',
        icon: Icons.favorite_outline_rounded,
      ),
      WellnessTip(
        title: 'No llegues con demasiada hambre a las comidas',
        body:
            'Hacer comidas completas y regulares evita que los antojos se disparen a última hora de la tarde.',
        tag: 'Bienestar de hoy · Antojos',
        icon: Icons.restaurant_outlined,
      ),
      WellnessTip(
        title: 'Un toque de magnesio natural',
        body:
            'Los antojos de chocolate son clásicos antes de la regla: el cacao puro, las almendras y el plátano aportan magnesio y energía estable.',
        tag: 'Bienestar de hoy · Antojos',
        icon: Icons.eco_outlined,
      ),
      WellnessTip(
        title: 'Bebe un vaso de agua o una infusión aromática',
        body:
            'Una infusión de canela, vainilla o rooibos aporta un toque dulce y reconfortante entre horas.',
        tag: 'Bienestar de hoy · Antojos',
        icon: Icons.local_cafe_outlined,
      ),
      WellnessTip(
        title: 'Disfruta con calma y sin prohibiciones',
        body:
            'Saborear tranquilamente lo que te apetece en lugar de comerlo con prisa ayuda a escuchar mejor tu saciedad.',
        tag: 'Bienestar de hoy · Antojos',
        icon: Icons.spa_outlined,
      ),
    ],
    SymptomType.nausea: [
      WellnessTip(
        title: 'Tomas pequeñas y suaves cada pocas horas',
        body:
            'Comer porciones ligeras (tostada, arroz blanco, manzana asada o crema suave) evita tanto el estómago vacío como las digestiones pesadas.',
        tag: 'Alivio de hoy · Náuseas',
        icon: Icons.rice_bowl_outlined,
      ),
      WellnessTip(
        title: 'Infusión de jengibre a sorbos cortos',
        body:
            'El jengibre templado o el agua fresca con unas gotas de limón suelen asentar suavemente el estómago.',
        tag: 'Alivio de hoy · Náuseas',
        icon: Icons.local_cafe_outlined,
      ),
      WellnessTip(
        title: 'Evita olores muy fuertes y frituras hoy',
        body:
            'Ventilar bien la cocina y optar por platos cocidos o a la plancha hace el día mucho más cómodo.',
        tag: 'Alivio de hoy · Náuseas',
        icon: Icons.air_rounded,
      ),
      WellnessTip(
        title: 'Descansa semiincorporada tras comer',
        body:
            'Evitar tumbarte completamente justo después de comer ayuda a que el estómago se asiente mejor.',
        tag: 'Alivio de hoy · Náuseas',
        icon: Icons.airline_seat_recline_normal_rounded,
      ),
      WellnessTip(
        title: 'Hidrátate poco a poco',
        body:
            'En lugar de beber un vaso entero de golpe, da pequeños sorbos de agua fresca cada 10–15 minutos.',
        tag: 'Alivio de hoy · Náuseas',
        icon: Icons.water_drop_outlined,
      ),
    ],
    SymptomType.insomnia: [
      WellnessTip(
        title: 'Mantén el dormitorio fresco y ventilado',
        body:
            'En la segunda mitad del ciclo sube ligeramente la temperatura corporal; una habitación fresca facilita conciliar el sueño.',
        tag: 'Descanso de hoy · Insomnio',
        icon: Icons.nights_stay_outlined,
      ),
      WellnessTip(
        title: 'Desconecta pantallas 30 minutos antes',
        body:
            'Cambiar el móvil por lectura ligera, música suave o una ducha tibia avisa a tu cerebro de que es momento de descansar.',
        tag: 'Descanso de hoy · Insomnio',
        icon: Icons.bedtime_outlined,
      ),
      WellnessTip(
        title: 'Evita cafeína a partir del mediodía',
        body:
            'Cambiar el café de la tarde por manzanilla, melisa o tila ayuda a llegar a la noche con menos activación.',
        tag: 'Descanso de hoy · Insomnio',
        icon: Icons.local_cafe_outlined,
      ),
      WellnessTip(
        title: 'Vacía la mente en un papel antes de acostarte',
        body:
            'Anotar 3 cosas pendientes para mañana evita darles vueltas en la cama cuando intentas dormir.',
        tag: 'Descanso de hoy · Insomnio',
        icon: Icons.edit_note_rounded,
      ),
      WellnessTip(
        title: 'Respiración 4-6 para bajar revoluciones',
        body:
            'Inhala contando hasta 4 y exhala despacio contando hasta 6 durante dos minutos para relajar el pulso.',
        tag: 'Descanso de hoy · Insomnio',
        icon: Icons.self_improvement_rounded,
      ),
    ],
  };

  // ---------------------------------------------------------------------------
  // 3. VARIANTES POR ÁNIMO (Irritabilidad, Ansiedad, Sensibilidad)
  // ---------------------------------------------------------------------------
  static const Map<MoodType, List<WellnessTip>> _moodTips = {
    MoodType.irritable: [
      WellnessTip(
        title: 'Pausa de 5 minutos antes de responder',
        body:
            'Cuando la paciencia está baja por cambios hormonales, respirar hondo y alejarte un momento del ruido evita desgastes innecesarios.',
        tag: 'Bienestar emocional · Irritabilidad',
        icon: Icons.self_improvement_rounded,
      ),
      WellnessTip(
        title: 'Mueve el cuerpo para soltar tensión',
        body:
            'Un paseo a paso ligero o poner tu canción favorita ayuda a descargar la tensión acumulada en pocos minutos.',
        tag: 'Bienestar emocional · Irritabilidad',
        icon: Icons.directions_walk_rounded,
      ),
      WellnessTip(
        title: 'Revisa si tienes hambre o cansancio',
        body:
            'La irritabilidad se amplifica mucho con el estómago vacío o tras dormir poco. Un snack nutritivo y agua pueden cambiar tu tarde.',
        tag: 'Bienestar emocional · Irritabilidad',
        icon: Icons.restaurant_outlined,
      ),
      WellnessTip(
        title: 'Simplifica tu lista de hoy',
        body:
            'Recortar compromisos no esenciales y darte un rato de silencio te ayuda a recuperar la calma.',
        tag: 'Bienestar emocional · Irritabilidad',
        icon: Icons.spa_outlined,
      ),
      WellnessTip(
        title: 'Recuerda que es pasajero',
        body:
            'Reconocer que hoy estás más reactiva ya es un gran paso: trátate con la misma amabilidad con la que tratarías a una amiga.',
        tag: 'Bienestar emocional · Irritabilidad',
        icon: Icons.favorite_border_rounded,
      ),
    ],
    MoodType.anxious: [
      WellnessTip(
        title: 'Ancla tu atención en la respiración',
        body:
            'Haz cinco exhalaciones más largas que la inhalación: es una forma sencilla y directa de indicar calma a tu sistema nervioso.',
        tag: 'Bienestar emocional · Ansiedad',
        icon: Icons.air_rounded,
      ),
      WellnessTip(
        title: 'Reduce estimulantes por hoy',
        body:
            'Sustituir el café por una infusión relajante de tila o manzanilla evita que se acelere aún más la sensación de nerviosismo.',
        tag: 'Bienestar emocional · Ansiedad',
        icon: Icons.local_cafe_outlined,
      ),
      WellnessTip(
        title: 'Divide lo que te preocupa en un solo paso',
        body:
            'Cuando la mente va muy rápido, elegir una única tarea pequeña y manejable devuelve sensación de control.',
        tag: 'Bienestar emocional · Ansiedad',
        icon: Icons.check_circle_outline_rounded,
      ),
      WellnessTip(
        title: 'Cambia de escenario unos minutos',
        body:
            'Dar un breve paseo al aire libre o lavarte la cara con agua fresca ayuda a cortar el bucle de pensamientos.',
        tag: 'Bienestar emocional · Ansiedad',
        icon: Icons.wb_sunny_outlined,
      ),
      WellnessTip(
        title: 'Habla con alguien de confianza',
        body:
            'Compartir en voz alta cómo te sientes suele quitarle peso a la preocupación y recordarte que no tienes que cargarlo sola.',
        tag: 'Bienestar emocional · Ansiedad',
        icon: Icons.volunteer_activism_outlined,
      ),
    ],
    MoodType.sensitive: [
      WellnessTip(
        title: 'Date un espacio de calma hoy',
        body:
            'Estar más emocional en ciertos días del ciclo es totalmente normal. Protege tu energía y elige planes tranquilos.',
        tag: 'Bienestar emocional · Sensibilidad',
        icon: Icons.volunteer_activism_outlined,
      ),
      WellnessTip(
        title: 'Pequeños gestos que reconfortan',
        body:
            'Una ducha caliente, música suave o ver una serie que ya conoces ayudan a sentirte arropada sin esfuerzo.',
        tag: 'Bienestar emocional · Sensibilidad',
        icon: Icons.spa_outlined,
      ),
      WellnessTip(
        title: 'Escribe lo que sientes sin filtros',
        body:
            'Aprovecha las notas diarias de Fluva para desahogarte en dos líneas: poner nombre a las emociones aligera la mente.',
        tag: 'Bienestar emocional · Sensibilidad',
        icon: Icons.edit_note_rounded,
      ),
      WellnessTip(
        title: 'Evita decisiones precipitadas hoy',
        body:
            'Si algo te remueve más de lo habitual, date 24 horas antes de responder o tomar decisiones importantes.',
        tag: 'Bienestar emocional · Sensibilidad',
        icon: Icons.schedule_rounded,
      ),
      WellnessTip(
        title: 'Descanso y buena compañía',
        body:
            'Dormir bien y rodearte de personas con las que puedes ser tú misma hace estos días mucho más suaves.',
        tag: 'Bienestar emocional · Sensibilidad',
        icon: Icons.favorite_border_rounded,
      ),
    ],
  };

  // ---------------------------------------------------------------------------
  // 4. VARIANTES DE ESTADO ESPECIAL: RETRASO MENSTRUAL (6 variantes tranquilas)
  // ---------------------------------------------------------------------------
  static const List<WellnessTip> _latePeriodTips = [
    WellnessTip(
      title: 'Un retraso puntual es muy frecuente',
      body:
          'El ciclo no es un reloj exacto. Una semana con más estrés o menos horas de sueño puede desplazar la ovulación unos días y retrasar la regla.',
      tag: 'Retraso menstrual · Calma',
      icon: Icons.schedule_rounded,
    ),
    WellnessTip(
      title: 'Cambios de rutina, viajes o descanso',
      body:
          'Viajar, cambiar horarios de sueño o vivir días intensos influye de forma natural y temporal en el ritmo hormonal.',
      tag: 'Retraso menstrual · Causas comunes',
      icon: Icons.flight_takeoff_rounded,
    ),
    WellnessTip(
      title: 'Alimentación y ejercicio intenso',
      body:
          'Cambios recientes en tu alimentación, peso o un aumento brusco de entrenamiento pueden hacer que tu cuerpo retrase unos días la menstruación.',
      tag: 'Retraso menstrual · Causas comunes',
      icon: Icons.fitness_center_rounded,
    ),
    WellnessTip(
      title: 'Observa tus síntomas con tranquilidad',
      body:
          'Anota cómo te sientes hoy en Fluva. Muchas veces la regla simplemente llega unos días más tarde por un desajuste hormonal pasajero.',
      tag: 'Retraso menstrual · Seguimiento',
      icon: Icons.edit_note_rounded,
    ),
    WellnessTip(
      title: 'Si existe posibilidad de embarazo',
      body:
          'Si has mantenido relaciones sin protección, hacer una prueba de embarazo pasados unos días de retraso te dará claridad y tranquilidad.',
      tag: 'Retraso menstrual · Información neutra',
      icon: Icons.info_outline_rounded,
    ),
    WellnessTip(
      title: 'Cuida tu descanso mientras esperas',
      body:
          'Mantener horarios regulares de sueño, hidratarte bien y reducir la tensión diaria ayuda a que tu cuerpo recupere su equilibrio habitual.',
      tag: 'Retraso menstrual · Autocuidado',
      icon: Icons.spa_outlined,
    ),
  ];

  // ---------------------------------------------------------------------------
  // 5. VARIANTES DE ESTADO VACÍO (6 variantes para empezar sin datos)
  // ---------------------------------------------------------------------------
  static const List<WellnessTip> _emptyStateTips = [
    WellnessTip(
      title: 'Empieza a conocer tu propio ritmo',
      body:
          'No necesitas saberlo todo hoy. Cuando te baje la regla o notes algún síntoma, regístralo en un toque y Fluva irá aprendiendo tu patrón real.',
      tag: 'Primeros pasos · Bienestar',
      icon: Icons.spa_outlined,
    ),
    WellnessTip(
      title: 'Cada ciclo es único (y casi ninguno dura 28 días exactos)',
      body:
          'Variar unos días entre un mes y otro es completamente normal. Cuantos más ciclos anotes, más personalizadas serán tus predicciones.',
      tag: 'Autoconocimiento · Fluva',
      icon: Icons.autorenew_rounded,
    ),
    WellnessTip(
      title: 'Registra también tu energía y estado de ánimo',
      body:
          'Aunque no estés con la regla, anotar si hoy te sientes con energía, cansada o sensible te ayuda a descubrir cómo cambia tu bienestar a lo largo del mes.',
      tag: 'Primeros pasos · Registro diario',
      icon: Icons.sentiment_satisfied_alt_rounded,
    ),
    WellnessTip(
      title: 'Pequeños hábitos diarios que suman',
      body:
          'Hidratarte bien, caminar un rato al aire libre y respetar tus horas de sueño son la base para encontrarte mejor en cualquier momento del ciclo.',
      tag: 'Bienestar general · Hábitos',
      icon: Icons.wb_sunny_outlined,
    ),
    WellnessTip(
      title: 'Tus datos se quedan solo en tu teléfono',
      body:
          'Puedes anotar tus síntomas y notas personales con total tranquilidad: todo se guarda localmente en tu dispositivo.',
      tag: 'Privacidad · Fluva',
      icon: Icons.lock_outline_rounded,
    ),
    WellnessTip(
      title: 'Explora la guía por temas cuando te apetezca',
      body:
          'En la pestaña Consejos encontrarás lecturas cortas y prácticas sobre alivio de molestias, alimentación, energía y mitos frecuentes.',
      tag: 'Primeros pasos · Guía',
      icon: Icons.menu_book_rounded,
    ),
  ];

  // ---------------------------------------------------------------------------
  // 6. EXPLORAR POR TEMAS (Alivio, Alimentación, Energía, Fases, Mitos)
  // ---------------------------------------------------------------------------
  static const List<GuideArticle> articles = [
    // ALIVIO
    GuideArticle(
      id: 'alivio-colicos',
      category: GuideCategory.relief,
      title: 'Gestos sencillos que alivian los cólicos',
      readTime: '2 min',
      summary:
          'Calor local, infusiones templadas y movilidad suave para relajar la tensión pélvica.',
      paragraphs: [
        'Las molestias menstruales leves se deben a las contracciones naturales del útero al renovar el endometrio.',
        '• Calor local (bolsa de agua o parche térmico): relaja la musculatura y mejora la circulación en el bajo vientre.',
        '• Infusión de jengibre o manzanilla y una buena hidratación templada.',
        '• Estiramientos suaves de cadera y espalda baja combinados con respiración lenta.',
      ],
    ),
    GuideArticle(
      id: 'alivio-hinchazon',
      category: GuideCategory.relief,
      title: 'Cómo sentirte más ligera ante la hinchazón',
      readTime: '2 min',
      summary:
          'Ajustes cotidianos de hidratación, potasio y paseo suave para los días premenstruales.',
      paragraphs: [
        'En los últimos días antes de la regla es muy común retener algo más de agua por los cambios hormonales.',
        'Beber agua con regularidad, caminar 20 minutos, moderar la sal ultraprocesada y sumar plátano, calabacín o infusión de hinojo suele aliviar esa pesadez en pocos días.',
      ],
    ),
    GuideArticle(
      id: 'alivio-lumbar',
      category: GuideCategory.relief,
      title: 'Descargar la espalda baja en 5 minutos',
      readTime: '2 min',
      summary:
          'Posturas de descanso y calor seco para relajar la zona lumbar durante el periodo.',
      paragraphs: [
        'La tensión pélvica a menudo se refleja en la espalda baja. La postura del niño, balancear suavemente las rodillas al pecho y dormir de lado con un cojín entre las piernas ayudan a aliviar esa carga.',
      ],
    ),

    // ALIMENTACIÓN
    GuideArticle(
      id: 'alimentacion-hierro',
      category: GuideCategory.nutrition,
      title: 'Hierro y vitamina C durante la regla',
      readTime: '2 min',
      summary:
          'Combinaciones de platos cotidianos para reponer energía sin dietas estrictas.',
      paragraphs: [
        'No necesitas menús complicados: combinar alimentos ricos en hierro (lentejas, garbanzos, espinacas, huevo o pescado) con un poco de vitamina C (naranja, kiwi, fresas o pimiento) mejora notablemente su absorción.',
      ],
    ),
    GuideArticle(
      id: 'alimentacion-lutea',
      category: GuideCategory.nutrition,
      title: 'Cómo acompañar los antojos premenstruales',
      readTime: '2 min',
      summary:
          'Carbohidratos complejos, magnesio y saciedad estable en la fase lútea.',
      paragraphs: [
        'Antes de la regla tu cuerpo pide un poco más de energía. Incluir avena, arroz integral, boniato, frutos secos y un par de onzas de chocolate negro (+75% cacao) ayuda a mantener estable tu glucosa y disfrutar sin culpa.',
      ],
    ),

    // ENERGÍA
    GuideArticle(
      id: 'energia-entreno',
      category: GuideCategory.energy,
      title: 'Adaptar el ejercicio a tu nivel de energía',
      readTime: '2 min',
      summary:
          'Por qué unos días te apetece entrenar fuerte y otros prefieres caminar o estirar.',
      paragraphs: [
        'Durante la fase folicular y la ovulación muchas mujeres sienten más vitalidad para entrenamientos de fuerza o cardio. En los primeros días de regla o final de la fase lútea, bajar la intensidad hacia pilates, yoga o caminatas mantiene el hábito sin agotar tu cuerpo.',
      ],
    ),
    GuideArticle(
      id: 'energia-sueno',
      category: GuideCategory.energy,
      title: 'Por qué cambia tu sueño a lo largo del mes',
      readTime: '2 min',
      summary:
          'Temperatura corporal y rutinas suaves para descansar mejor antes de la regla.',
      paragraphs: [
        'En la segunda mitad del ciclo la progesterona eleva ligeramente tu temperatura basal. Mantener el dormitorio fresco, cenar ligero y dejar las pantallas media hora antes facilita un sueño mucho más reparador.',
      ],
    ),

    // FASES
    GuideArticle(
      id: 'fases-resumen',
      category: GuideCategory.phases,
      title: 'Las 4 fases de tu ciclo explicadas fácil',
      readTime: '2 min',
      summary:
          'Qué ocurre en las fases menstrual, folicular, ovulación y lútea de forma sencilla.',
      paragraphs: [
        '1. Menstrual: comienza el primer día de sangrado; el cuerpo se renueva y suele pedir calma.',
        '2. Folicular: suben los estrógenos y suele aumentar la claridad mental y la energía.',
        '3. Ovulación: ocurre aproximadamente 14 días antes de tu próxima regla; es el punto álgido de vitalidad.',
        '4. Lútea: predomina la progesterona y el cuerpo pide descanso y comidas estables antes de iniciar un nuevo ciclo.',
      ],
    ),
    GuideArticle(
      id: 'fases-fertil',
      category: GuideCategory.phases,
      title: 'Cómo se estima la ventana fértil',
      readTime: '2 min',
      summary:
          'Por qué abarca los 5 días previos a la ovulación más el día de la ovulación.',
      paragraphs: [
        'La ventana fértil incluye los 5 días anteriores a la ovulación y el propio día de la ovulación. Como factores cotidianos como el estrés o los viajes pueden desplazar la ovulación, las fechas del calendario son orientativas y no sustituyen a un método anticonceptivo.',
      ],
    ),

    // MITOS
    GuideArticle(
      id: 'mitos-28dias',
      category: GuideCategory.myths,
      title: 'Mito: "Un ciclo sano dura 28 días exactos"',
      readTime: '2 min',
      summary:
          'Por qué tener ciclos de 21, 25 o 33 días puede ser completamente normal.',
      paragraphs: [
        'Solo una minoría de mujeres tiene ciclos clavados de 28 días. Un rango habitual oscila entre 21 y 35 días, y variar un par de días de un mes a otro es completamente fisiológico.',
      ],
    ),
    GuideArticle(
      id: 'mitos-deporte',
      category: GuideCategory.myths,
      title: 'Mito: "No se debe hacer deporte con la regla"',
      readTime: '2 min',
      summary:
          'Moverte a tu ritmo libera endorfinas que suelen aliviar las molestias.',
      paragraphs: [
        'No existe ninguna prohibición general para hacer ejercicio durante la menstruación. Escuchar a tu cuerpo y adaptar la intensidad (caminar, estirar, nadar o entrenar suave) suele sentar muy bien.',
      ],
    ),
  ];
}
