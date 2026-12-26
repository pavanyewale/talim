/// What an exercise is called, what it trains and how to coach it.
class Move {
  const Move(this.name, this.gear, this.muscles, this.label, this.setup,
      this.out, this.back, this.watch,
      {this.isYoga = false, this.sided = false});

  final String name, gear, label;
  final Set<String> muscles;

  /// Three steps in order, then the mistake to watch for.
  final String setup, out, back, watch;

  /// Poses that only appear in yoga. Their [gear] is the Sanskrit name or a chair.
  final bool isYoga;

  /// In yoga, held once on the left and once on the right.
  final bool sided;
}

/// The ids are the ones in assets/talim-3d/talim-3d.js.
const Map<String, Move> moves = {
  'walk': Move('Brisk walk', 'Treadmill', {'calves', 'quads'}, 'Calves, thighs', 'Stand tall and let your arms swing.', 'Land on the heel, push off the toes.', 'Go faster until talking takes a little effort.', 'Holding the rails takes work away from your legs.'),
  'bike': Move('Easy cycling', 'Stationary bike', {'quads', 'hams'}, 'Thighs', 'Set the seat so your knee stays slightly bent at the bottom.', 'Push down through the ball of your foot.', 'Keep a steady, light pace.', 'Rocking hips mean the seat is too high.'),
  'jacks': Move('Jumping jacks', 'No equipment', {'shoulders', 'calves'}, 'Shoulders, calves', 'Feet together, arms by your sides.', 'Jump wide and sweep your arms overhead.', 'Jump back in and lower your arms.', 'Land softly with your knees slightly bent.'),
  'circles': Move('Arm circles', 'No equipment', {'shoulders'}, 'Shoulders', 'Hold your arms straight out to the sides.', 'Draw slow, even circles.', 'Reverse direction halfway through.', 'Keep your shoulders down, away from your ears.'),
  'squat': Move('Bodyweight squat', 'No equipment', {'quads', 'glutes'}, 'Thighs, glutes', 'Feet shoulder width, toes slightly out.', 'Sit back and down with your chest up.', 'Push through your whole foot to stand.', 'Don’t let your knees fall inward.'),
  'bench': Move('Bench press', 'Barbell and bench', {'chest', 'triceps'}, 'Chest, triceps', 'Feet flat, shoulder blades squeezed together.', 'Lower the bar to your mid chest.', 'Press up until your arms are straight.', 'Use a spotter or safety arms for heavy sets.'),
  'press': Move('Shoulder press', 'Dumbbells and bench', {'shoulders', 'triceps'}, 'Shoulders, triceps', 'Back against the pad, dumbbells at ear level.', 'Press up until your arms are nearly straight.', 'Lower slowly to ear level.', 'Don’t arch your lower back off the pad.'),
  'pushup': Move('Push-up', 'No equipment', {'chest', 'triceps'}, 'Chest, triceps', 'Hands under shoulders, body in one line.', 'Lower your chest towards the floor.', 'Push the floor away.', 'Keep your hips level. No sagging.'),
  'raise': Move('Lateral raise', 'Dumbbells', {'shoulders'}, 'Side shoulders', 'Stand tall with your elbows slightly bent.', 'Lift out to shoulder height.', 'Lower slowly to your sides.', 'If you have to swing, the weight is too heavy.'),
  'pushdown': Move('Triceps pushdown', 'Cable machine', {'triceps'}, 'Triceps', 'Elbows tucked in at your sides.', 'Push the bar down until your arms are straight.', 'Let it rise slowly to chest height.', 'Only your forearms should move.'),
  'pulldown': Move('Lat pulldown', 'Lat pulldown machine', {'back', 'biceps'}, 'Back, biceps', 'Thighs under the pad, wide grip.', 'Pull the bar to your upper chest.', 'Let it rise until your arms are long.', 'Pull with your elbows, not your hands.'),
  'row': Move('Seated cable row', 'Cable row machine', {'back', 'biceps'}, 'Back, biceps', 'Feet on the plates, back straight.', 'Pull the handle to your stomach.', 'Reach forward slowly, chest up.', 'Don’t rock back to move the weight.'),
  'curl': Move('Biceps curl', 'Dumbbells', {'biceps'}, 'Biceps', 'Palms forward, elbows by your ribs.', 'Curl the dumbbells up to your shoulders.', 'Lower all the way down slowly.', 'Keep your elbows still.'),
  'bsquat': Move('Barbell squat', 'Barbell and rack', {'quads', 'glutes'}, 'Thighs, glutes', 'Bar on your upper back, feet shoulder width.', 'Sit down between your hips.', 'Drive up through your whole foot.', 'Set the safety arms just below your lowest point.'),
  'legpress': Move('Leg press', 'Leg press machine', {'quads', 'glutes'}, 'Thighs, glutes', 'Feet shoulder width, lower back on the pad.', 'Bend your knees and bring the plate in.', 'Push away. Stop just before your knees lock.', 'If your hips lift off the pad, go less deep.'),
  'legext': Move('Leg extension', 'Leg extension machine', {'quads'}, 'Front of thighs', 'Line your knees up with the machine’s pivot.', 'Straighten your legs and pause.', 'Lower slowly under control.', 'Don’t kick the weight up.'),
  'rdl': Move('Romanian deadlift', 'Barbell', {'hams', 'glutes'}, 'Hamstrings, glutes', 'Hold the bar at your thighs, knees soft.', 'Push your hips back, bar close to your legs.', 'Squeeze your glutes and stand tall.', 'Keep your back flat. Stop when it starts to round.'),
  'lunge': Move('Split squat', 'Dumbbells', {'quads', 'glutes'}, 'Thighs, glutes', 'Take a long stance, back heel up.', 'Drop your back knee towards the floor.', 'Push up through your front foot.', 'Do all reps on one leg, then switch.'),
  'plank': Move('Forearm plank', 'No equipment', {'abs'}, 'Core', 'Elbows under your shoulders.', 'Squeeze your glutes and brace your stomach.', 'Breathe slowly and hold the line.', 'Stop the set when your hips start to drop.'),
  'crunch': Move('Crunch', 'Floor mat', {'abs'}, 'Abs', 'Lie back, knees bent, hands by your ears.', 'Curl your shoulders off the floor.', 'Lower slowly without resting.', 'Don’t pull on your neck.'),
  'fold': Move('Forward fold', 'Stretch', {'hams'}, 'Hamstrings', 'Stand with your knees soft.', 'Hang forward and let your head go heavy.', 'Sink a little deeper on each breath out.', 'A gentle pull is right. Sharp pain is not.'),
  'quad': Move('Standing quad stretch', 'Stretch', {'quads'}, 'Front of thighs', 'Stand tall. Hold a wall if you need to.', 'Pull your heel towards your glutes.', 'Keep your knees close together.', 'Switch legs halfway.'),
  'child': Move('Child’s pose', 'Stretch', {'back'}, 'Back', 'Kneel and sit back on your heels.', 'Reach your arms long in front of you.', 'Breathe into your lower back.', 'Put a towel under sore knees.'),
  'cobra': Move('Cobra stretch', 'Stretch', {'abs'}, 'Front of body', 'Lie face down, hands beside your ribs.', 'Lift your chest with your elbows bent.', 'Keep your hips on the floor.', 'Stop before your lower back pinches.'),
  'march': Move('High-knee march', 'No equipment', {'quads', 'abs'}, 'Thighs, core', 'Stand tall with your elbows bent.', 'Lift one knee to hip height.', 'Swap legs in a steady rhythm.', 'Hold a wall if you feel unsteady.'),
  'sitstand': Move('Sit to stand', 'Sturdy chair', {'quads', 'glutes'}, 'Thighs, glutes', 'Sit near the front of the chair, feet flat.', 'Lean forward and stand up.', 'Lower slowly until you touch the seat.', 'Put the chair against a wall so it can’t slide.'),
  'balance': Move('One-leg balance', 'No equipment', {'quads', 'glutes'}, 'Balance, legs', 'Stand beside a wall or a chair.', 'Lift one foot and hold steady.', 'Look at one fixed point ahead.', 'Switch legs halfway. Hold on whenever you need to.'),
  'bridge': Move('Glute bridge', 'Floor mat', {'glutes', 'hams'}, 'Glutes, hamstrings', 'Lie back, knees bent, feet flat.', 'Push through your heels and lift your hips.', 'Lower slowly to the floor.', 'Stop when your body makes a straight line.'),
  'mountain': Move('Mountain pose', 'Tadasana', {'back', 'shoulders'}, 'Posture, shoulders', 'Stand tall, feet under your hips.', 'Breathe in and sweep your arms overhead.', 'Reach up and relax your shoulders.', 'Keep your ribs soft. Don’t lean back.', isYoga: true),
  'tree': Move('Tree pose', 'Vrikshasana', {'quads', 'glutes', 'calves'}, 'Balance, legs', 'Stand tall and shift onto one leg.', 'Place your foot on your inner thigh or calf.', 'Press palms together overhead and breathe.', 'Never press your foot against your knee.', isYoga: true, sided: true),
  'warrior1': Move('Warrior 1', 'Virabhadrasana I', {'quads', 'glutes', 'shoulders'}, 'Thighs, shoulders', 'Stand at the back of your mat.', 'Step forward, bend your front knee, arms up.', 'Press your back heel down and breathe.', 'Keep your front knee above your ankle.', isYoga: true, sided: true),
  'warrior2': Move('Warrior 2', 'Virabhadrasana II', {'quads', 'glutes', 'shoulders'}, 'Thighs, shoulders', 'Take a wide stance, front toes out.', 'Bend your front knee and open your arms.', 'Look over your front hand and breathe.', 'Don’t let your front knee fall inward.', isYoga: true, sided: true),
  'triangle': Move('Triangle pose', 'Trikonasana', {'hams', 'abs'}, 'Hamstrings, waist', 'Take a wide stance, arms out.', 'Reach out, then lower your hand to your shin.', 'Open your chest and breathe.', 'Rest your hand higher if your knee bends.', isYoga: true, sided: true),
  'dog': Move('Downward dog', 'Adho Mukha Svanasana', {'hams', 'calves', 'shoulders'}, 'Hamstrings, shoulders', 'Start in a high plank.', 'Lift your hips up and back.', 'Press your hands down and breathe.', 'Bend your knees if your back rounds.', isYoga: true),
  'catcow': Move('Cat and cow', 'Marjaryasana', {'back', 'abs'}, 'Spine', 'Hands under shoulders, knees under hips.', 'Breathe out and round your back up.', 'Breathe in, drop your belly and look ahead.', 'Move slowly, one breath each way.', isYoga: true),
  'chairp': Move('Chair pose', 'Utkatasana', {'quads', 'glutes'}, 'Thighs, glutes', 'Stand with your feet together.', 'Sit back and reach your arms up.', 'Keep your weight in your heels and breathe.', 'Your knees should not pass your toes.', isYoga: true),
  'boat': Move('Boat pose', 'Navasana', {'abs', 'quads'}, 'Core', 'Sit with your knees bent.', 'Lean back and lift your legs.', 'Lift your chest and breathe.', 'Keep your knees bent if your back rounds.', isYoga: true),
  'seat': Move('Easy seat', 'Sukhasana', {'back'}, 'Posture, breathing', 'Sit with your legs crossed.', 'Breathe in slowly through your nose.', 'Breathe out slowly and relax your shoulders.', 'Sit on a cushion if your knees are high.', isYoga: true),
  'twist': Move('Seated twist', 'Parivrtta Sukhasana', {'back', 'abs'}, 'Spine, waist', 'Sit tall with your legs crossed.', 'Turn, with one hand behind you.', 'Grow taller, then turn a little more.', 'Turn from your waist, not your neck.', isYoga: true, sided: true),
  'savasana': Move('Resting pose', 'Savasana', {}, 'Whole body', 'Lie on your back, palms up.', 'Let your feet fall open.', 'Let your breathing slow down.', 'Put a cushion under your knees if your back aches.', isYoga: true),
  'chairarms': Move('Chair reach', 'Sturdy chair', {'shoulders', 'back'}, 'Shoulders, posture', 'Sit tall, feet flat on the floor.', 'Breathe in and lift your arms.', 'Reach up and relax your neck.', 'Lift only as high as feels easy.', isYoga: true),
  'chairtwist': Move('Chair twist', 'Sturdy chair', {'back', 'abs'}, 'Spine, waist', 'Sit tall near the front of the chair.', 'Turn and hold the back of the chair.', 'Breathe out and turn a little more.', 'Keep both feet flat on the floor.', isYoga: true, sided: true),
};
