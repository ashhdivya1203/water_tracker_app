import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_vibrate/flutter_vibrate.dart';

class WaterIntakeHomePage extends StatefulWidget {
  const WaterIntakeHomePage({super.key});

  @override
  State<WaterIntakeHomePage> createState() => _WaterIntakeHomePageState();
}

class _WaterIntakeHomePageState extends State<WaterIntakeHomePage> {
  int _waterIntake = 0;
  int _dailyGoal = 8;
  final List<int> _dailyGoalOptions = [8, 10, 12];
  final player = AudioPlayer();
  bool _isDialogShowing = false; // Track if dialog is already showing

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    SharedPreferences pref = await SharedPreferences.getInstance();
    int savedIntake = pref.getInt('waterIntake') ?? 0;
    int savedGoal = pref.getInt('dailyGoal') ?? 8;

    setState(() {
      _waterIntake = savedIntake;
      _dailyGoal = savedGoal;
    });

    // Check if goal was already reached when loading
    if (savedIntake >= savedGoal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isDialogShowing) {
          _showGoalReachedDialog();
        }
      });
    }
  }

  Future<void> _playSound() async {
    try {
      await player.play(AssetSource('sounds/tap.mp3'));
    } catch (e) {
      // Handle audio error gracefully
      print('Audio playback error: $e');
    }
  }

  Future<void> _incrementWaterIntake() async {
    SharedPreferences pref = await SharedPreferences.getInstance();
    int previousIntake = _waterIntake;
    int newIntake = _waterIntake + 1;
    
    // Update state first
    setState(() {
      _waterIntake = newIntake;
    });
    
    // Save to preferences
    await pref.setInt('waterIntake', newIntake);

    // Play sound and vibration
    _playSound();
    if (await Vibrate.canVibrate) {
      Vibrate.feedback(FeedbackType.medium);
    }

    // Check if goal is reached for the first time
    if (newIntake >= _dailyGoal && previousIntake < _dailyGoal && !_isDialogShowing) {
      // Use a small delay to ensure the UI has updated
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted && !_isDialogShowing) {
          _showGoalReachedDialog();
        }
      });
    }
  }

  Future<void> _resetWaterIntake() async {
    SharedPreferences pref = await SharedPreferences.getInstance();
    setState(() {
      _waterIntake = 0;
    });
    await pref.setInt('waterIntake', 0);
    _isDialogShowing = false; // Reset dialog flag
  }

  Future<void> _setDailyGoal(int newGoal) async {
    SharedPreferences pref = await SharedPreferences.getInstance();
    setState(() {
      _dailyGoal = newGoal;
    });
    await pref.setInt('dailyGoal', newGoal);

    // Check if current intake already meets new goal
    if (_waterIntake >= newGoal && !_isDialogShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isDialogShowing) {
          _showGoalReachedDialog();
        }
      });
    }
  }

  Future<void> _showGoalReachedDialog() async {
    if (!mounted || _isDialogShowing) return;
    
    _isDialogShowing = true;
    
    showDialog(
      context: context,
      barrierDismissible: false, // Prevent dismissing by tapping outside
      builder: (context) => AlertDialog(
        title: const Text('🎉 Goal Reached!'),
        content: Text('Congratulations! You\'ve reached your daily goal of $_dailyGoal glasses. Keep up the great work!'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _isDialogShowing = false; // Reset flag when dialog is closed
            },
            child: const Text('Awesome!'),
          ),
        ],
      ),
    ).then((_) {
      // Ensure flag is reset even if dialog is dismissed in other ways
      _isDialogShowing = false;
    });
  }

  Future<void> _showResetConfirmationDialog() async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Intake?'),
        content: const Text('Do you want to reset your water intake count to 0?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _resetWaterIntake();
              Navigator.pop(context);
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double progress = _waterIntake / _dailyGoal;
    bool goalReached = _waterIntake >= _dailyGoal;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF56CCF2), Color(0xFF2F80ED)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Daily Water Intake',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 30),
                  CircularPercentIndicator(
                    radius: 120,
                    lineWidth: 15.0,
                    percent: progress.clamp(0.0, 1.0),
                    center: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$_waterIntake / $_dailyGoal',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          'glasses',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    progressColor: goalReached ? Colors.green : Colors.white,
                    backgroundColor: Colors.white24,
                    animation: true,
                    animationDuration: 500,
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: goalReached ? Colors.green : Colors.white,
                      foregroundColor: goalReached ? Colors.white : Colors.blueAccent,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    onPressed: goalReached ? null : _incrementWaterIntake,
                    child: Text(
                      goalReached ? '🎉 Goal Reached!' : '💧 Add a Glass',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Daily Goal: ',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        DropdownButton<int>(
                          value: _dailyGoal,
                          dropdownColor: Colors.white,
                          underline: Container(),
                          items: _dailyGoalOptions.map((int value) {
                            return DropdownMenuItem<int>(
                              value: value,
                              child: Text('$value Glasses'),
                            );
                          }).toList(),
                          onChanged: (int? newValue) {
                            if (newValue != null) _setDailyGoal(newValue);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: _showResetConfirmationDialog,
                    child: const Text('Reset Intake'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}