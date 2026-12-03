import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../controllers/cycle_controller.dart';
import '../data/recommendations_data.dart';
import '../widgets/ad_banner_placeholder.dart';
import '../widgets/medical_disclaimer_card.dart';

class TipsScreen extends StatefulWidget {
  const TipsScreen({
    super.key,
    required this.controller,
  });

  final CycleController controller;

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen> {
  GuideCategory _selectedCategory = GuideCategory.relief;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);
    final dailyTips = widget.controller.todayRecommendations;
    final snapshot = widget.controller.snapshot;
    final phase = snapshot.currentPhase;
    final accent =
        snapshot.hasCycleData ? palette.phaseAccent(phase) : palette.periodColor;
    final softBg = snapshot.hasCycleData
        ? palette.phaseBackground(phase)
        : palette.periodSoft;

    final filteredArticles = RecommendationsEngine.articles
        .where((a) => a.category == _selectedCategory)
        .toList();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              // Bloque superior: "Para ti hoy" (máximo 2-3 consejos)
              Text(
                'Para ti hoy',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                snapshot.hasCycleData
                    ? 'Selección personalizada para tu situación de hoy. Cada día rota con nuevas ideas.'
                    : 'Consejos iniciales de bienestar que se adaptarán a tu ciclo en cuanto registres tu regla o síntomas.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                ),
              ),
              const SizedBox(height: 12),
              ...dailyTips.map(
                (tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: softBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              tip.icon,
                              color: accent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tip.tag,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  tip.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  tip.body,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Bloque inferior: "Explorar por temas" con chips y tarjetas desplegables
              Text(
                'Explorar por temas',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Elige un tema y despliega la tarjeta que quieras leer.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: GuideCategory.values
                      .map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            avatar: Icon(cat.icon, size: 16),
                            label: Text(cat.label),
                            selected: _selectedCategory == cat,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = cat),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),
              ...filteredArticles.map(
                (article) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ExpandableTopicCard(article: article),
                ),
              ),
              const SizedBox(height: 8),
              const MedicalDisclaimerCard(),
            ],
          ),
        ),
        const AdBannerPlaceholder(),
      ],
    );
  }
}

class _ExpandableTopicCard extends StatelessWidget {
  const _ExpandableTopicCard({required this.article});

  final GuideArticle article;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: palette.ovulationSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              article.category.icon,
              size: 18,
              color: palette.ovulationColor,
            ),
          ),
          title: Text(
            article.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              '${article.summary} · ${article.readTime}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
              ),
            ),
          ),
          children: article.paragraphs
              .map(
                (p) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      p,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
