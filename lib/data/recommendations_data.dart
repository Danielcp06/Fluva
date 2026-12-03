import 'package:flutter/material.dart';
import '../models/cycle_models.dart';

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
  phases('Fases del ciclo', Icons.autorenew_rounded),
  painRelief('Alivio de dolores', Icons.healing_rounded),
  nutrition('Alimentación', Icons.restaurant_rounded),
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

  static const Map<CyclePhase, List<WellnessTip>> _phaseTips = {
    CyclePhase.menstrual: [
      WellnessTip(
        title: 'Prioriza hierro y platos templados',
        body:
            'Durante el sangrado, combina lentejas, espinacas, huevo o frutos secos con vitamina C (naranja, kiwi o pimiento) para mejorar la absorción de hierro.',
        tag: 'Alimentación · Fase menstrual',
        icon: Icons.soup_kitchen_outlined,
      ),
      WellnessTip(
        title: 'Movimiento suave y sin presión',
        body:
            'Caminar 20 minutos, hacer movilidad de cadera o yoga restaurativo ayuda a aliviar la tensión pélvica sin agotar tus reservas.',
        tag: 'Ejercicio · Fase menstrual',
        icon: Icons.self_improvement_rounded,
      ),
    ],
    CyclePhase.follicular: [
      WellnessTip(
        title: 'Aprovecha el impulso de energía',
        body:
            'El aumento progresivo de estrógenos favorece el aprendizaje, la planificación y los entrenamientos de fuerza o cardio moderado.',
        tag: 'Energía · Fase folicular',
        icon: Icons.fitness_center_rounded,
      ),
      WellnessTip(
        title: 'Frescura y probióticos en tus comidas',
        body:
            'Incluye verduras crujientes, proteínas magras, semillas de calabaza y fermentados como yogur natural o kéfir para acompañar tu metabolismo.',
        tag: 'Alimentación · Fase folicular',
        icon: Icons.eco_outlined,
      ),
    ],
    CyclePhase.ovulation: [
      WellnessTip(
        title: 'Momento álgido de vitalidad',
        body:
            'Sueles sentir mayor agilidad comunicativa y resistencia física. Recuerda hidratarte bien antes y después de entrenar.',
        tag: 'Energía · Ovulación',
        icon: Icons.bolt_rounded,
      ),
      WellnessTip(
        title: 'Antioxidantes y fibra vegetal',
        body:
            'Frutos rojos, brócoli, aguacate y agua abundante ayudan al hígado a metabolizar el pico hormonal de mitad de ciclo.',
        tag: 'Alimentación · Ovulación',
        icon: Icons.water_drop_outlined,
      ),
    ],
    CyclePhase.luteal: [
      WellnessTip(
        title: 'Estabiliza tu glucosa y descansa más',
        body:
            'En la fase lútea sube tu gasto basal. Opta por avena, boniato, arroz integral, plátano y magnesio para reducir antojos bruscos y dormir mejor.',
        tag: 'Autocuidado · Fase lútea',
        icon: Icons.bedtime_outlined,
      ),
      WellnessTip(
        title: 'Entrenamiento constante sin sobrecarga',
        body:
            'Pilates, fuerza con cargas moderadas o natación sientan genial cuando notas el cuerpo algo más pesado los días previos a la regla.',
        tag: 'Ejercicio · Fase lútea',
        icon: Icons.pool_rounded,
      ),
    ],
  };

  static const Map<SymptomType, WellnessTip> _symptomTips = {
    SymptomType.cramps: WellnessTip(
      title: 'Alivio práctico para los cólicos de hoy',
      body:
          'Aplica calor local en el bajo vientre durante 15-20 minutos, prueba una infusión de jengibre o manzanilla y realiza respiraciones diafragmáticas tumbada con rodillas flexionadas.',
      tag: 'Según tus síntomas · Cólicos',
      icon: Icons.local_fire_department_outlined,
    ),
    SymptomType.headache: WellnessTip(
      title: 'Cuida el dolor de cabeza hormonal',
      body:
          'Bebe un vaso grande de agua, baja el brillo de las pantallas, ventila la habitación y aplica frío suave en sienes o nuca.',
      tag: 'Según tus síntomas · Dolor de cabeza',
      icon: Icons.visibility_off_outlined,
    ),
    SymptomType.bloating: WellnessTip(
      title: 'Desinflama y alivia la retención',
      body:
          'Reduce hoy la sal ultraprocesada y las bebidas con gas. Infusiones de hinojo o menta y un paseo suave tras comer ayudan mucho.',
      tag: 'Según tus síntomas · Hinchazón',
      icon: Icons.air_rounded,
    ),
    SymptomType.fatigue: WellnessTip(
      title: 'Escucha el cansancio de tu cuerpo',
      body:
          'Hoy no necesitas rendir al 100%. Adelanta 30 minutos tu hora de dormir y prioriza comidas completas con proteína y hierro.',
      tag: 'Según tus síntomas · Fatiga',
      icon: Icons.battery_charging_full_rounded,
    ),
    SymptomType.backache: WellnessTip(
      title: 'Descarga la zona lumbar',
      body:
          'La postura del niño (rodillas al pecho o apoyadas en cojín) durante 3 minutos y el calor seco en la zona baja de la espalda relajan la musculatura.',
      tag: 'Según tus síntomas · Dolor lumbar',
      icon: Icons.airline_seat_flat_outlined,
    ),
    SymptomType.breastTenderness: WellnessTip(
      title: 'Confort para la sensibilidad mamaria',
      body:
          'Usa sujetadores suaves sin aros, modera la cafeína un par de días y evita roces en entrenamientos de alto impacto.',
      tag: 'Según tus síntomas · Sensibilidad',
      icon: Icons.checkroom_outlined,
    ),
    SymptomType.acne: WellnessTip(
      title: 'Rutina suave para tu piel hoy',
      body:
          'Limpia el rostro sin frotar ni usar exfoliantes agresivos. Evita tocar los granitos y mantén limpia la funda de la almohada.',
      tag: 'Según tus síntomas · Piel',
      icon: Icons.spa_outlined,
    ),
    SymptomType.cravings: WellnessTip(
      title: 'Gestiona los antojos sin culpa',
      body:
          'Combina un par de onzas de chocolate negro (+75% cacao) con yogur griego y nueces: sacia de verdad y aporta magnesio.',
      tag: 'Según tus síntomas · Antojos',
      icon: Icons.favorite_outline_rounded,
    ),
    SymptomType.nausea: WellnessTip(
      title: 'Comidas pequeñas y suaves',
      body:
          'Haz tomas ligeras cada 3 horas (tostada, arroz blanco, manzana asada o infusión de jengibre a pequeños sorbos) evitando frituras.',
      tag: 'Según tus síntomas · Náuseas',
      icon: Icons.local_cafe_outlined,
    ),
    SymptomType.insomnia: WellnessTip(
      title: 'Prepara un descanso reparador',
      body:
          'En la fase premenstrual sube ligeramente tu temperatura corporal: mantén el dormitorio fresco y deja el móvil fuera de la cama 30 min antes.',
      tag: 'Según tus síntomas · Descanso',
      icon: Icons.nights_stay_outlined,
    ),
  };

  /// Genera la lista priorizada de recomendaciones personalizadas para hoy.
  static List<WellnessTip> buildDailyRecommendations({
    required CyclePhase phase,
    required DailyLog? todayLog,
  }) {
    final results = <WellnessTip>[];
    if (todayLog != null) {
      for (final s in todayLog.symptoms) {
        final tip = _symptomTips[s];
        if (tip != null) results.add(tip);
      }
    }
    results.addAll(_phaseTips[phase] ?? const []);
    return results;
  }

  static const List<GuideArticle> articles = [
    GuideArticle(
      id: 'cuatro-fases',
      category: GuideCategory.phases,
      title: 'Las 4 fases de tu ciclo explicadas fácil',
      readTime: '2 min',
      summary:
          'Entiende qué ocurre con tus hormonas desde el primer día de regla hasta el inicio del siguiente ciclo.',
      paragraphs: [
        'El ciclo menstrual comienza el primer día de sangrado rojo franco (día 1) y termina justo el día antes de tu siguiente regla. Aunque la media estadística es de 28 días, un ciclo adulto sano suele oscilar entre 21 y 35 días.',
        '1. Fase menstrual: descienden estrógenos y progesterona y el endometrio se desprende. Es normal sentir menor energía los primeros dos días.',
        '2. Fase folicular: los folículos ováricos maduran y sube el estrógeno. Suele mejorar el ánimo, la concentración y la recuperación muscular.',
        '3. Ovulación: se libera el óvulo (aproximadamente 14 días antes de la próxima regla). Es el momento de máxima fertilidad del ciclo.',
        '4. Fase lútea: predomina la progesterona. El cuerpo pide calma, más descanso y nutrientes estables. Si no hay embarazo, bajan las hormonas e inicia un nuevo ciclo.',
      ],
    ),
    GuideArticle(
      id: 'ventana-fertil',
      category: GuideCategory.phases,
      title: '¿Cómo funciona realmente la ventana fértil?',
      readTime: '2 min',
      summary:
          'Por qué los días fértiles duran alrededor de 6 días y por qué un calendario no sustituye a un anticonceptivo.',
      paragraphs: [
        'El óvulo vive entre 12 y 24 horas tras salir del ovario, pero los espermatozoides pueden sobrevivir hasta 5 días en el moco cervical fértil. Por eso la ventana fértil abarca los 5 días previos a la ovulación y el día de la ovulación.',
        'Recuerda: el estrés, viajes, infecciones o cambios de sueño pueden adelantar o retrasar la ovulación incluso en mujeres muy regulares. Por ello, las predicciones de calendario son orientativas y no deben usarse como método anticonceptivo.',
      ],
    ),
    GuideArticle(
      id: 'aliviar-colicos',
      category: GuideCategory.painRelief,
      title: '5 gestos reales para calmar el dolor menstrual',
      readTime: '3 min',
      summary:
          'Qué funciona según la evidencia cotidiana y cuándo conviene consultar con ginecología.',
      paragraphs: [
        'Los cólicos primarios están causados por las prostaglandinas, sustancias que contraen el útero para expulsar el endometrio.',
        '• Calor local continuo (bolsa de agua o parche térmico a 40 °C): relaja el músculo uterino y mejora el flujo sanguíneo local.',
        '• Infusión de jengibre o manzanilla y buena hidratación.',
        '• Estiramientos suaves de pelvis y zona lumbar junto con respiración lenta.',
        'Importante: si el dolor te impide hacer tu vida diaria cada mes o no cede con medidas habituales, consulta siempre con tu profesional de salud para descartar endometriosis u otras causas.',
      ],
    ),
    GuideArticle(
      id: 'dolor-lumbar-hinchazon',
      category: GuideCategory.painRelief,
      title: 'Hinchazón y pesadez premenstrual: cómo sentirte más ligera',
      readTime: '2 min',
      summary:
          'Pequeños ajustes de hidratación, potasio y movimiento que reducen la retención de líquidos.',
      paragraphs: [
        'En los últimos días de la fase lútea los cambios de progesterona y aldosterona favorecen retener algo más de agua.',
        'Beber más agua (no menos), caminar a paso ligero 25 minutos y priorizar alimentos frescos ricos en potasio y magnesio (plátano, aguacate, espinacas, legumbres) ayuda a que esa sensación desaparezca en pocos días.',
      ],
    ),
    GuideArticle(
      id: 'alimentacion-ciclica',
      category: GuideCategory.nutrition,
      title: 'Qué comer en cada etapa sin dietas complicadas',
      readTime: '3 min',
      summary:
          'Ideas sencillas de platos cotidianos para acompañar tus niveles de hierro y energía.',
      paragraphs: [
        'No necesitas menús rígidos: basta con pequeños guiños a lo que tu cuerpo pide en cada fase.',
        'Durante la regla, suma hierro + vitamina C (por ejemplo, lentejas con pimiento rojo o espinacas con naranja de postre). En fase folicular y ovulación prioriza platos frescos, pescado, huevos y verduras variadas.',
        'En la fase lútea, incluye carbohidratos complejos de absorción lenta (avena, patata cocida, pan integral de masa madre) junto con proteína y grasas saludables para mantener estable tu saciedad.',
      ],
    ),
    GuideArticle(
      id: 'mitos-frecuentes',
      category: GuideCategory.myths,
      title: '4 mitos muy extendidos sobre la menstruación',
      readTime: '2 min',
      summary:
          'Desmontamos creencias comunes sobre el ciclo de 28 días, el deporte con la regla y el dolor intenso.',
      paragraphs: [
        'Mito 1: "Un ciclo sano dura exactamente 28 días". Falso: solo una minoría clava los 28 días; variar unos pocos días entre un mes y otro es completamente fisiológico.',
        'Mito 2: "No se debe hacer ejercicio durante la regla". Falso: adaptar la intensidad suele liberar endorfinas que reducen las molestias.',
        'Mito 3: "El dolor incapacitante es normal". Falso: sentir molestia leve es frecuente, pero un dolor que te bloquea merece valoración médica.',
        'Mito 4: "Durante la regla no es posible quedarse embarazada". En ciclos cortos con sangrados largos, la ventana fértil puede solaparse con el final del sangrado.',
      ],
    ),
  ];
}
