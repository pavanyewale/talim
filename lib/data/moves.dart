/// What an exercise is called, what it trains and how to coach it.
class Move {
  const Move(this.name, this.gear, this.muscles, this.label, this.setup,
      this.out, this.back, this.watch,
      {this.isYoga = false});

  final String name, gear, label;
  final Set<String> muscles;

  /// Three steps in order, then the mistake to watch for.
  final String setup, out, back, watch;

  /// Yoga poses hold in the middle and are drawn barefoot.
  final bool isYoga;
}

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
  // Yoga
  'mountain': Move('Mountain pose', 'Tadasana', {'quads', 'shoulders'}, 'Posture, legs', 'Stand tall, feet under your hips.', 'Breathe in and sweep your arms overhead.', 'Breathe out and lower them slowly.', 'Keep your ribs down and your shoulders soft.', isYoga: true),
  'tree': Move('Tree pose', 'Vrikshasana', {'quads', 'glutes'}, 'Balance, legs', 'Shift your weight onto one foot.', 'Place the other foot on your inner thigh or calf.', 'Raise your arms and look at one still point.', 'Never press your foot into the side of your knee.', isYoga: true),
  'sidebend': Move('Standing side bend', 'Urdhva hastasana', {'back', 'shoulders'}, 'Sides, shoulders', 'Stand tall and reach both arms up.', 'Lean to one side from your ribs.', 'Breathe into the long side.', 'Bend sideways only. Don’t tip forward.', isYoga: true),
  'chairpose': Move('Chair pose', 'Utkatasana', {'quads', 'glutes'}, 'Thighs, glutes', 'Stand with your feet together, arms up.', 'Sit back as if onto a chair.', 'Keep your weight in your heels and breathe.', 'Your knees should not go far past your toes.', isYoga: true),
  'warrior1': Move('Warrior one', 'Virabhadrasana I', {'quads', 'glutes', 'shoulders'}, 'Legs, shoulders', 'Step one foot back, heel down.', 'Bend your front knee over your ankle.', 'Reach up and turn your hips forward.', 'Shorten your stance if your lower back pinches.', isYoga: true),
  'warrior2': Move('Warrior two', 'Virabhadrasana II', {'quads', 'glutes', 'shoulders'}, 'Legs, shoulders', 'Take a wide stance, front toes turned out.', 'Bend your front knee over your ankle.', 'Reach both arms wide and look past your hand.', 'Don’t let your front knee fall inward.', isYoga: true),
  'triangle': Move('Triangle pose', 'Trikonasana', {'hams', 'abs'}, 'Hamstrings, sides', 'Stand wide with both legs straight.', 'Reach out over your front leg, then down.', 'Open your chest and reach your top arm up.', 'Rest your hand on your shin, never on your knee.', isYoga: true),
  'downdog': Move('Downward dog', 'Adho mukha svanasana', {'hams', 'calves', 'shoulders'}, 'Hamstrings, shoulders', 'Start on hands and knees, toes tucked.', 'Lift your hips up and back.', 'Press your hands down and lengthen your back.', 'Bend your knees if your back rounds.', isYoga: true),
  'catcow': Move('Cat and cow', 'Marjaryasana', {'back', 'abs'}, 'Spine, core', 'Hands under shoulders, knees under hips.', 'Breathe out and round your back up.', 'Breathe in, drop your belly and look ahead.', 'Move slowly. Stop before anything pinches.', isYoga: true),
  'boat': Move('Boat pose', 'Navasana', {'abs', 'quads'}, 'Core, thighs', 'Sit with your knees bent and lean back a little.', 'Lift your feet and reach your arms forward.', 'Straighten your legs only if your back stays long.', 'Bend your knees when your lower back rounds.', isYoga: true),
  'seatfold': Move('Seated forward fold', 'Paschimottanasana', {'hams', 'back'}, 'Hamstrings, back', 'Sit with your legs long in front of you.', 'Fold forward from your hips.', 'Hold your shins and soften on each breath out.', 'Don’t pull hard. Bend your knees if you need to.', isYoga: true),
  'twist': Move('Seated twist', 'Parivrtta sukhasana', {'abs', 'back'}, 'Spine, core', 'Sit tall with your legs crossed.', 'Turn from your ribs, one hand behind you.', 'Grow taller as you breathe in.', 'Don’t use your arms to force the turn.', isYoga: true),
  'breathe': Move('Seated breathing', 'Sukhasana', {}, 'Breath, calm', 'Sit tall with your hands on your knees.', 'Breathe in through your nose for four.', 'Breathe out for six.', 'If you feel dizzy, go back to normal breathing.', isYoga: true),
  'corpse': Move('Final rest', 'Shavasana', {}, 'Whole body', 'Lie on your back, arms by your sides.', 'Let your feet fall open.', 'Let each breath out be long and easy.', 'Put a pillow under your knees if your back aches.', isYoga: true),
  'yogachild': Move('Child’s pose', 'Balasana', {'back'}, 'Back', 'Kneel and sit back on your heels.', 'Reach your arms long in front of you.', 'Breathe into your lower back.', 'Put a towel under sore knees.', isYoga: true),
  'yogacobra': Move('Cobra pose', 'Bhujangasana', {'back', 'abs'}, 'Back, front of body', 'Lie face down, hands beside your ribs.', 'Lift your chest with your elbows bent.', 'Keep your hips on the floor.', 'Stop before your lower back pinches.', isYoga: true),
  'yogabridge': Move('Bridge pose', 'Setu bandhasana', {'glutes', 'hams'}, 'Glutes, hamstrings', 'Lie back, knees bent, feet flat.', 'Push through your feet and lift your hips.', 'Hold, and keep your knees apart.', 'Don’t turn your head while your hips are up.', isYoga: true),
  'yogaplank': Move('Plank pose', 'Phalakasana', {'abs', 'shoulders'}, 'Core, shoulders', 'Hands under shoulders, body in one line.', 'Push the floor away and squeeze your legs.', 'Breathe slowly and hold the line.', 'Drop your knees when your hips start to sag.', isYoga: true),
  'chairarms': Move('Seated arm raise', 'Sturdy chair', {'shoulders'}, 'Shoulders, posture', 'Sit tall near the front, feet flat.', 'Breathe in and sweep your arms up.', 'Breathe out and lower them slowly.', 'Only lift as high as feels easy.', isYoga: true),
  'chairtwist': Move('Seated chair twist', 'Sturdy chair', {'abs', 'back'}, 'Spine, core', 'Sit tall with your feet flat.', 'Turn slowly and hold the back of the chair.', 'Look over your shoulder and breathe.', 'Don’t pull yourself round with your arms.', isYoga: true),
  'chairfold': Move('Seated chair fold', 'Sturdy chair', {'back', 'hams'}, 'Back, hamstrings', 'Sit with your feet wide and flat.', 'Slide your hands down your legs.', 'Let your head hang and breathe.', 'Come up slowly so you don’t feel dizzy.', isYoga: true),
  'chaircat': Move('Seated cat and cow', 'Sturdy chair', {'back', 'abs'}, 'Spine, core', 'Sit tall with your hands on your thighs.', 'Breathe out and round your back.', 'Breathe in and lift your chest.', 'Keep the movement small and slow.', isYoga: true),
};
