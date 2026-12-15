import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../main_layout.dart';
import '../services/analytics_service.dart';
import '../widgets/ad_component.dart';
import '../widgets/modern_chip.dart';

class TankVolumeCalculator extends StatefulWidget {
  const TankVolumeCalculator({super.key, this.onSizeSelected});

  /// Optional callback invoked when the user taps "Use This Size" in the
  /// results card. Receives the calculated gallons and litres values.
  /// Used when this calculator is opened from the onboarding flow.
  final void Function(double gallons, double liters)? onSizeSelected;

  @override
  TankVolumeCalculatorState createState() => TankVolumeCalculatorState();
}

class TankVolumeCalculatorState extends State<TankVolumeCalculator> {
  String _shape = 'Rectangle';
  String _units = 'Inches';
  String _cylinderType = 'Full';

  final _lengthController = TextEditingController();
  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  final _diameterController = TextEditingController();
  final _edgeController = TextEditingController();
  final _fullWidthController = TextEditingController();

  String _gallons = '';
  String _liters = '';
  String _pounds = '';
  String _kilograms = '';

  final Map<String, IconData> shapeIcons = {
    'Rectangle': Icons.rectangle_outlined,
    'Cube': Icons.square_outlined,
    'Cylinder': Icons.circle_outlined,
    'Hexagonal': Icons.hexagon_outlined,
    'BowFront': Icons.architecture_outlined,
  };

  final Map<String, String> shapeDimensionImages = {
    'Rectangle': 'assets/images/system/rectangle_calc.webp',
    'Cube': 'assets/images/system/cube_calc.webp',
    'Cylinder': 'assets/images/system/cylinder_calc.webp',
    'Hexagonal': 'assets/images/system/hexagonal_prism.webp',
    'BowFront': 'assets/images/system/bowfront_calc.webp',
  };

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _diameterController.dispose();
    _edgeController.dispose();
    _fullWidthController.dispose();
    super.dispose();
  }

  void _showDimensionImage(BuildContext context, String imagePath) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDarkTheme
        ? Colors.black.withOpacity(0.95)
        : Colors.white.withOpacity(0.95);
    final iconColor = isDarkTheme ? Colors.white : Colors.black;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Scaffold(
            backgroundColor: backgroundColor,
            body: SafeArea(
              child: Stack(
                children: [
                  Center(
                    child: InteractiveViewer(
                      maxScale: 5,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDarkTheme
                                ? Colors.white.withOpacity(0.9)
                                : Colors.grey[100],
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Image.asset(
                            imagePath,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 300,
                                height: 300,
                                decoration: BoxDecoration(
                                  color: isDarkTheme
                                      ? Colors.grey[800]
                                      : Colors.grey[200],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      size: 64,
                                      color: isDarkTheme
                                          ? Colors.grey[400]
                                          : Colors.grey[600],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Image not available',
                                      style: TextStyle(
                                        color: isDarkTheme
                                            ? Colors.grey[400]
                                            : Colors.grey[600],
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Path: $imagePath',
                                      style: TextStyle(
                                        color: isDarkTheme
                                            ? Colors.grey[600]
                                            : Colors.grey[500],
                                        fontSize: 12,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      decoration: BoxDecoration(
                        color: backgroundColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: IconButton(
                        icon: Icon(Icons.close, color: iconColor),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _calculateVolume() {
    final length = double.tryParse(_lengthController.text) ?? 0;
    final width = double.tryParse(_widthController.text) ?? 0;
    final height = double.tryParse(_heightController.text) ?? 0;
    final diameter = double.tryParse(_diameterController.text) ?? 0;
    final edge = double.tryParse(_edgeController.text) ?? 0;
    final fullWidth = double.tryParse(_fullWidthController.text) ?? 0;

    // Log calculator usage
    AnalyticsService.logCalculatorUsed(
      calculatorType: 'tank_volume',
      inputData: {
        'shape': _shape,
        'units': _units,
        'cylinder_type': _cylinderType,
        'has_dimensions':
            (length > 0 || width > 0 || height > 0 || diameter > 0 || edge > 0)
            ? 'true'
            : 'false',
      },
    );

    double volume = 0;
    final radius = diameter / 2.0;

    switch (_shape) {
      case 'Cube':
        volume = pow(length, 3).toDouble();
        break;
      case 'Cylinder':
        final fullCylinderVolume = pi * pow(radius, 2) * height;
        switch (_cylinderType) {
          case 'Half':
            volume = fullCylinderVolume / 2;
            break;
          case 'Corner':
            volume = fullCylinderVolume / 4;
            break;
          default:
            volume = fullCylinderVolume;
        }
        break;
      case 'Hexagonal':
        volume = (3 * sqrt(3.0) / 2) * pow(edge, 2) * height;
        break;
      case 'BowFront':
        double bowDepth = fullWidth - width;
        if (bowDepth <= 0) {
          volume = length * width * height;
        } else {
          double r = (pow(length / 2, 2) + pow(bowDepth, 2)) / (2 * bowDepth);
          double theta = 2 * asin((length / 2) / r);
          double segmentArea = pow(r, 2) / 2 * (theta - sin(theta));
          volume = (length * width * height) + (segmentArea * height);
        }
        break;
      case 'Rectangle':
      default:
        volume = length * width * height;
        break;
    }

    double conversionGallons = 0;
    double conversionLiters = 0;
    switch (_units) {
      case 'Inches':
        conversionGallons = 0.004329;
        conversionLiters = 0.0163871;
        break;
      case 'Feet':
        conversionGallons = 7.48052;
        conversionLiters = 28.3168;
        break;
      case 'cm':
        conversionGallons = 0.000264172;
        conversionLiters = 0.001;
        break;
      case 'Meters':
        conversionGallons = 264.172;
        conversionLiters = 1000;
        break;
    }

    final double gallonsResult = volume * conversionGallons;
    final double litersResult = volume * conversionLiters;
    final double poundsResult = gallonsResult * 8.34;
    final double kilogramsResult = litersResult;

    setState(() {
      _gallons = gallonsResult.toStringAsFixed(2);
      _liters = litersResult.toStringAsFixed(2);
      _pounds = poundsResult.toStringAsFixed(2);
      _kilograms = kilogramsResult.toStringAsFixed(2);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return MainLayout(
      title: l10n.tankVolumeCalculator,
      bottomNavigationBar: const AdBanner(),
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Text(
            l10n.tankVolumeCalculator,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          _buildSectionTitle(context, l10n.shape),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14.0,
            runSpacing: 12.0,
            children: shapeIcons.keys.map((shapeName) {
              final selected = _shape == shapeName;
              final shapeLabels = {
                'Rectangle': l10n.shapeRectangle,
                'Cube': l10n.shapeCube,
                'Cylinder': l10n.shapeCylinder,
                'Hexagonal': l10n.shapeHexagonal,
                'BowFront': l10n.shapeBowFront,
              };
              return ModernSelectableChip(
                label: shapeLabels[shapeName] ?? shapeName,
                icon: shapeIcons[shapeName],
                selected: selected,
                onTap: () {
                  setState(() {
                    _shape = shapeName;
                    if (shapeName != 'Cylinder') {
                      _cylinderType = 'Full';
                    }
                  });
                },
              );
            }).toList(),
          ),
          if (_shape == 'Cylinder') ...[
            const SizedBox(height: 16),
            _buildSectionTitle(context, l10n.cylinderType),
            Builder(
              builder: (context) {
                final cylinderTypeLabels = {
                  'Full': l10n.cylinderFull,
                  'Half': l10n.cylinderHalf,
                  'Corner': l10n.cylinderCorner,
                };
                return Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12.0,
                  runSpacing: 10.0,
                  children: ['Full', 'Half', 'Corner'].map((typeName) {
                    final selected = _cylinderType == typeName;
                    return ModernSelectableChip(
                      label: cylinderTypeLabels[typeName]!,
                      selected: selected,
                      dense: true,
                      selectedColor: Theme.of(context).colorScheme.tertiary,
                      selectedTextColor: Theme.of(
                        context,
                      ).colorScheme.onTertiary,
                      onTap: () {
                        setState(() {
                          _cylinderType = typeName;
                        });
                      },
                    );
                  }).toList(),
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          _buildSectionTitle(context, l10n.units),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12.0,
            runSpacing: 10.0,
            children: ['Inches', 'Feet', 'cm', 'Meters'].map((unitName) {
              final selected = _units == unitName;
              final unitLabels = {
                'Inches': l10n.unitInches,
                'Feet': l10n.unitFeet,
                'cm': l10n.unitCm,
                'Meters': l10n.unitMeters,
              };
              return ModernSelectableChip(
                label: unitLabels[unitName] ?? unitName,
                selected: selected,
                dense: true,
                selectedColor: Theme.of(context).colorScheme.secondary,
                selectedTextColor: Theme.of(context).colorScheme.onSecondary,
                onTap: () {
                  setState(() {
                    _units = unitName;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const BannerAdWidget(),
          const SizedBox(height: 16),
          Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 22.0,
              ),
              child: _renderInputs(),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _calculateVolume,
                icon: const Icon(Icons.calculate_outlined),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 28,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                  ),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                ),
                label: Text(l10n.calculate),
              ),
              if (shapeDimensionImages.containsKey(_shape)) ...[
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: () => _showDimensionImage(
                    context,
                    shapeDimensionImages[_shape]!,
                  ),
                  child: Tooltip(
                    message: 'View $_shape dimensions',
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.6),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          decoration: BoxDecoration(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? Colors.white.withOpacity(0.9)
                                : Colors.grey[100],
                          ),
                          child: Stack(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(4),
                                child: Image.asset(
                                  shapeDimensionImages[_shape]!,
                                  width: 42,
                                  height: 42,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.surfaceVariant,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Icon(
                                        Icons.image_outlined,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                        size: 20,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              Positioned(
                                bottom: 2,
                                right: 2,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary.withOpacity(0.8),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Icon(
                                    Icons.zoom_in,
                                    size: 12,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 22),
          if (_gallons.isNotEmpty) _buildResultsCard(),
        ],
      ),
    );
  }

  Widget _renderInputs() {
    final l10n = AppLocalizations.of(context)!;
    List<Widget> fields;
    switch (_shape) {
      case 'Cube':
        fields = [_buildTextField(_lengthController, l10n.sideLength)];
        break;
      case 'Cylinder':
        fields = [
          _buildTextField(_diameterController, l10n.diameter),
          _buildTextField(_heightController, l10n.height),
        ];
        break;
      case 'Hexagonal':
        fields = [
          _buildTextField(_edgeController, l10n.edgeLength),
          _buildTextField(_heightController, l10n.height),
        ];
        break;
      case 'BowFront':
        fields = [
          _buildTextField(_lengthController, l10n.lengthBack),
          _buildTextField(_widthController, l10n.widthSide),
          _buildTextField(_fullWidthController, l10n.fullWidth),
          _buildTextField(_heightController, l10n.height),
        ];
        break;
      case 'Rectangle':
      default:
        fields = [
          _buildTextField(_lengthController, l10n.lengthLabel),
          _buildTextField(_widthController, l10n.widthLabel),
          _buildTextField(_heightController, l10n.height),
        ];
    }

    return Wrap(
      spacing: 16.0,
      runSpacing: 16.0,
      alignment: WrapAlignment.center,
      children: fields.map((field) {
        return SizedBox(width: 190, child: field);
      }).toList(),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 18.0, bottom: 12.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.9),
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildResultsCard() {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final gallonsVal = double.tryParse(_gallons) ?? 0;
    final litersVal = double.tryParse(_liters) ?? 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Card(
          color: cs.surface,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildResultColumn(
                  l10n.volume,
                  '$_gallons gal',
                  '$_liters L',
                  cs.primary,
                ),
                _buildResultColumn(
                  l10n.weight,
                  '$_pounds lbs',
                  '$_kilograms kg',
                  Colors.green,
                ),
              ],
            ),
          ),
        ),
        // "Use This Size" button — only shown when launched from onboarding
        if (widget.onSizeSelected != null) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.check_circle_outline),
              label: Text(l10n.calculatorUseThisSize),
              onPressed: () {
                widget.onSizeSelected!(gallonsVal, litersVal);
                Navigator.of(context).pop();
              },
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResultColumn(
    String label,
    String value1,
    String value2,
    Color color,
  ) {
    return Flexible(
      child: Column(
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            value1,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            value2,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
