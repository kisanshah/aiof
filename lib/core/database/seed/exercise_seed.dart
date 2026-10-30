import '../../enums/enums.dart';

/// A database-agnostic seed record. Mapped to an [Exercises] companion by the
/// seeder on first launch. Kept as plain data so the curated content stays
/// readable and decoupled from Drift's generated types.
class SeedExercise {
  const SeedExercise({
    required this.name,
    required this.primary,
    required this.category,
    required this.equipment,
    this.secondary = const [],
    required this.prep,
    required this.steps,
    required this.tips,
    this.tracking,
  });

  final String name;
  final Muscle primary;
  final MuscleCategory category;
  final Equipment equipment;
  final List<Muscle> secondary;
  final String prep;
  final List<String> steps;
  final List<String> tips;

  /// How the exercise is measured. When null the seeder infers it from the
  /// equipment (bodyweight → reps-only, otherwise weight+reps); set it
  /// explicitly for holds that are timed (e.g. Plank).
  final TrackingType? tracking;
}

/// Curated ~55-exercise starter library spanning every muscle group and
/// equipment type. Expandable toward 200+ in a later content pass.
const List<SeedExercise> kSeedExercises = [
  // ─────────────────────────── CHEST ───────────────────────────
  SeedExercise(
    name: 'Barbell Bench Press',
    primary: Muscle.chest,
    category: MuscleCategory.chest,
    equipment: Equipment.barbell,
    secondary: [Muscle.triceps, Muscle.frontDelts],
    prep: 'Lie flat on the bench with eyes under the bar, feet planted, and a slight arch in the lower back.',
    steps: [
      'Grip the bar slightly wider than shoulder width and unrack it over your chest.',
      'Lower the bar under control to the mid-chest, elbows about 45°.',
      'Press back up until the arms are fully extended.',
    ],
    tips: [
      'Keep wrists stacked over elbows throughout.',
      'Drive your feet into the floor for a stable base.',
    ],
  ),
  SeedExercise(
    name: 'Incline Barbell Bench Press',
    primary: Muscle.chest,
    category: MuscleCategory.chest,
    equipment: Equipment.barbell,
    secondary: [Muscle.frontDelts, Muscle.triceps],
    prep: 'Set an adjustable bench to a 30–45° incline and lie back with eyes under the bar.',
    steps: [
      'Unrack and hold the bar over your upper chest.',
      'Lower to just below the collarbone with control.',
      'Press up and slightly back to lockout.',
    ],
    tips: [
      'Avoid setting the incline too steep or the shoulders take over.',
      'Keep shoulder blades retracted and down.',
    ],
  ),
  SeedExercise(
    name: 'Dumbbell Bench Press',
    primary: Muscle.chest,
    category: MuscleCategory.chest,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.triceps, Muscle.frontDelts],
    prep: 'Sit on a flat bench with a dumbbell on each thigh, then kick them up as you lie back.',
    steps: [
      'Start with the dumbbells at chest level, palms facing forward.',
      'Press both up until they nearly touch overhead.',
      'Lower under control to a deep stretch at chest level.',
    ],
    tips: [
      'Let the dumbbells travel in a slight arc.',
      'Control the eccentric — do not let them drop.',
    ],
  ),
  SeedExercise(
    name: 'Incline Dumbbell Press',
    primary: Muscle.chest,
    category: MuscleCategory.chest,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.frontDelts, Muscle.triceps],
    prep: 'Set the bench to ~30° and sit back with a dumbbell resting on each thigh.',
    steps: [
      'Bring the dumbbells to shoulder level, palms forward.',
      'Press upward until arms are extended.',
      'Lower slowly to stretch the upper chest.',
    ],
    tips: [
      'Keep the movement smooth at the top — no clanking.',
      'Tuck the elbows slightly to protect the shoulders.',
    ],
  ),
  SeedExercise(
    name: 'Dumbbell Fly',
    primary: Muscle.chest,
    category: MuscleCategory.chest,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.frontDelts],
    prep: 'Lie flat holding a dumbbell in each hand, pressed above the chest with a soft elbow bend.',
    steps: [
      'Open the arms wide in an arc, feeling a chest stretch.',
      'Stop when the elbows reach chest level.',
      'Squeeze the chest to bring the dumbbells back together.',
    ],
    tips: [
      'Maintain the same elbow angle the whole rep.',
      'Use a lighter weight and focus on the stretch.',
    ],
  ),
  SeedExercise(
    name: 'Cable Crossover',
    primary: Muscle.chest,
    category: MuscleCategory.chest,
    equipment: Equipment.cable,
    secondary: [Muscle.frontDelts],
    prep: 'Set both pulleys high, grab a handle in each hand, and step forward into a split stance.',
    steps: [
      'Start with arms out wide, a slight bend in the elbows.',
      'Bring the handles together in front of your hips.',
      'Squeeze, then return slowly to the stretched position.',
    ],
    tips: [
      'Lean slightly forward for a full contraction.',
      'Keep tension constant — do not rest at the top.',
    ],
  ),
  SeedExercise(
    name: 'Machine Chest Press',
    primary: Muscle.chest,
    category: MuscleCategory.chest,
    equipment: Equipment.machine,
    secondary: [Muscle.triceps, Muscle.frontDelts],
    prep: 'Adjust the seat so the handles align with mid-chest; sit with your back flat against the pad.',
    steps: [
      'Grip the handles and press forward to full extension.',
      'Pause briefly at the top.',
      'Return under control until you feel a chest stretch.',
    ],
    tips: [
      'Do not let the weight stack touch down between reps.',
      'Keep shoulders back against the pad.',
    ],
  ),
  SeedExercise(
    name: 'Push-Up',
    primary: Muscle.chest,
    category: MuscleCategory.chest,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.triceps, Muscle.frontDelts, Muscle.abs],
    prep: 'Start in a high plank with hands slightly wider than shoulders and body in a straight line.',
    steps: [
      'Lower your chest toward the floor, elbows at ~45°.',
      'Stop just above the ground.',
      'Press back up to full arm extension.',
    ],
    tips: [
      'Brace your core so the hips do not sag.',
      'Elevate the hands to scale the difficulty down.',
    ],
  ),
  SeedExercise(
    name: 'Chest Dip',
    primary: Muscle.chest,
    category: MuscleCategory.chest,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.triceps, Muscle.frontDelts],
    prep: 'Grip parallel bars and support your bodyweight with arms locked, torso leaning forward.',
    steps: [
      'Lower yourself by bending the elbows, chest leading.',
      'Descend until you feel a stretch across the chest.',
      'Press back up without fully locking out to keep tension.',
    ],
    tips: [
      'Lean forward more to bias the chest over triceps.',
      'Add a belt for weight once bodyweight is easy.',
    ],
  ),

  // ─────────────────────────── BACK ───────────────────────────
  SeedExercise(
    name: 'Deadlift',
    primary: Muscle.lowerBack,
    category: MuscleCategory.back,
    equipment: Equipment.barbell,
    secondary: [Muscle.glutes, Muscle.hamstrings, Muscle.traps, Muscle.lats],
    prep: 'Stand with mid-foot under the bar, shins close, and hinge to grip just outside the knees.',
    steps: [
      'Set a flat back, chest up, and take the slack out of the bar.',
      'Drive through the floor, extending hips and knees together.',
      'Lock out standing tall, then reverse the hinge to lower.',
    ],
    tips: [
      'Keep the bar dragging close to your body.',
      'Do not round the lower back — brace hard before pulling.',
    ],
  ),
  SeedExercise(
    name: 'Barbell Bent-Over Row',
    primary: Muscle.lats,
    category: MuscleCategory.back,
    equipment: Equipment.barbell,
    secondary: [Muscle.upperBack, Muscle.biceps, Muscle.rearDelts],
    prep: 'Hinge at the hips to ~45°, holding the bar with an overhand grip, back flat.',
    steps: [
      'Let the bar hang at arm’s length below the chest.',
      'Row it to the lower ribcage, driving the elbows back.',
      'Lower under control to a full stretch.',
    ],
    tips: [
      'Keep the torso angle fixed — no jerking upright.',
      'Squeeze the shoulder blades at the top.',
    ],
  ),
  SeedExercise(
    name: 'Pull-Up',
    primary: Muscle.lats,
    category: MuscleCategory.back,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.biceps, Muscle.upperBack],
    prep: 'Hang from a bar with an overhand grip slightly wider than shoulders, arms fully extended.',
    steps: [
      'Pull your elbows down and back to raise your chin over the bar.',
      'Squeeze the lats at the top.',
      'Lower with control to a dead hang.',
    ],
    tips: [
      'Initiate by depressing the shoulder blades.',
      'Use a band or assisted machine to scale down.',
    ],
  ),
  SeedExercise(
    name: 'Chin-Up',
    primary: Muscle.lats,
    category: MuscleCategory.back,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.biceps],
    prep: 'Hang from a bar with a shoulder-width underhand (supinated) grip.',
    steps: [
      'Pull yourself up until your chin clears the bar.',
      'Keep the chest tall and elbows tracking down.',
      'Lower slowly to full extension.',
    ],
    tips: [
      'The underhand grip lets the biceps assist more.',
      'Avoid swinging — keep the core braced.',
    ],
  ),
  SeedExercise(
    name: 'Lat Pulldown',
    primary: Muscle.lats,
    category: MuscleCategory.back,
    equipment: Equipment.cable,
    secondary: [Muscle.biceps, Muscle.upperBack],
    prep: 'Sit at the pulldown station, thighs under the pad, and grab the bar wider than shoulders.',
    steps: [
      'Pull the bar down to your upper chest, elbows driving down.',
      'Squeeze the lats at the bottom.',
      'Return the bar slowly overhead to a full stretch.',
    ],
    tips: [
      'Lean back only slightly — avoid using momentum.',
      'Think about pulling with the elbows, not the hands.',
    ],
  ),
  SeedExercise(
    name: 'Seated Cable Row',
    primary: Muscle.upperBack,
    category: MuscleCategory.back,
    equipment: Equipment.cable,
    secondary: [Muscle.lats, Muscle.biceps, Muscle.rearDelts],
    prep: 'Sit tall with feet on the platform, a slight knee bend, holding the handle at arm’s length.',
    steps: [
      'Pull the handle to your navel, driving the elbows back.',
      'Squeeze the shoulder blades together.',
      'Extend the arms forward under control.',
    ],
    tips: [
      'Keep the torso upright — do not rock back and forth.',
      'Pause for a beat at full contraction.',
    ],
  ),
  SeedExercise(
    name: 'One-Arm Dumbbell Row',
    primary: Muscle.lats,
    category: MuscleCategory.back,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.upperBack, Muscle.biceps],
    prep: 'Place one knee and hand on a bench, back flat, holding a dumbbell in the other hand.',
    steps: [
      'Let the dumbbell hang straight down.',
      'Row it to your hip, keeping the elbow close.',
      'Lower slowly to a full stretch.',
    ],
    tips: [
      'Keep the shoulders square to the floor.',
      'Drive the elbow toward the ceiling.',
    ],
  ),
  SeedExercise(
    name: 'Face Pull',
    primary: Muscle.rearDelts,
    category: MuscleCategory.back,
    equipment: Equipment.cable,
    secondary: [Muscle.upperBack, Muscle.traps],
    prep: 'Set a rope at face height; step back holding it with a neutral grip, arms extended.',
    steps: [
      'Pull the rope toward your face, splitting the ends apart.',
      'Aim the hands beside your ears, elbows high.',
      'Return slowly to the start.',
    ],
    tips: [
      'Great for shoulder health and posture.',
      'Use lighter weight and higher reps.',
    ],
  ),
  SeedExercise(
    name: 'Back Extension',
    primary: Muscle.lowerBack,
    category: MuscleCategory.back,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.glutes, Muscle.hamstrings],
    prep: 'Position hips on the pad of a hyperextension bench, ankles secured, torso hanging down.',
    steps: [
      'Hinge down until your torso is near vertical.',
      'Raise back up until your body forms a straight line.',
      'Avoid over-extending past neutral.',
    ],
    tips: [
      'Squeeze the glutes to finish the movement.',
      'Hold a plate to your chest to add resistance.',
    ],
  ),

  // ───────────────────────── SHOULDERS ─────────────────────────
  SeedExercise(
    name: 'Overhead Press',
    primary: Muscle.frontDelts,
    category: MuscleCategory.shoulders,
    equipment: Equipment.barbell,
    secondary: [Muscle.sideDelts, Muscle.triceps],
    prep: 'Stand with the bar racked at collarbone height, grip just outside the shoulders, core braced.',
    steps: [
      'Press the bar overhead, moving your head back slightly out of the way.',
      'Lock out with the bar over the mid-foot.',
      'Lower under control back to the collarbone.',
    ],
    tips: [
      'Squeeze the glutes to prevent leaning back.',
      'Keep the bar path vertical and close to your face.',
    ],
  ),
  SeedExercise(
    name: 'Dumbbell Shoulder Press',
    primary: Muscle.frontDelts,
    category: MuscleCategory.shoulders,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.sideDelts, Muscle.triceps],
    prep: 'Sit upright with back supported, dumbbells at shoulder height, palms facing forward.',
    steps: [
      'Press both dumbbells overhead until arms extend.',
      'Bring them together slightly at the top.',
      'Lower under control to ear level.',
    ],
    tips: [
      'Keep the core tight and ribs down.',
      'Do not clang the dumbbells at the top.',
    ],
  ),
  SeedExercise(
    name: 'Arnold Press',
    primary: Muscle.frontDelts,
    category: MuscleCategory.shoulders,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.sideDelts, Muscle.triceps],
    prep: 'Sit with dumbbells held in front at shoulder height, palms facing you.',
    steps: [
      'Rotate the palms outward as you press overhead.',
      'Finish with arms extended, palms facing forward.',
      'Reverse the rotation on the way down.',
    ],
    tips: [
      'Keep the motion smooth and controlled.',
      'Use lighter weight than a standard press.',
    ],
  ),
  SeedExercise(
    name: 'Dumbbell Lateral Raise',
    primary: Muscle.sideDelts,
    category: MuscleCategory.shoulders,
    equipment: Equipment.dumbbell,
    prep: 'Stand tall with a dumbbell in each hand at your sides, slight bend in the elbows.',
    steps: [
      'Raise the dumbbells out to the sides to shoulder height.',
      'Lead with the elbows, pinkies slightly up.',
      'Lower slowly back to your sides.',
    ],
    tips: [
      'Avoid shrugging — keep the traps relaxed.',
      'Use a controlled tempo, no swinging.',
    ],
  ),
  SeedExercise(
    name: 'Cable Lateral Raise',
    primary: Muscle.sideDelts,
    category: MuscleCategory.shoulders,
    equipment: Equipment.cable,
    prep: 'Set a low pulley, stand side-on, and hold the handle with the far hand across your body.',
    steps: [
      'Raise the arm out to the side to shoulder height.',
      'Keep a slight elbow bend throughout.',
      'Lower under constant tension.',
    ],
    tips: [
      'The cable keeps tension even at the bottom.',
      'Stand tall and avoid leaning away.',
    ],
  ),
  SeedExercise(
    name: 'Rear Delt Fly',
    primary: Muscle.rearDelts,
    category: MuscleCategory.shoulders,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.upperBack],
    prep: 'Hinge forward to ~45° with a dumbbell in each hand hanging below the chest.',
    steps: [
      'Raise the dumbbells out to the sides, elbows soft.',
      'Squeeze the rear delts and upper back.',
      'Lower slowly to the start.',
    ],
    tips: [
      'Lead with the elbows, not the hands.',
      'Keep the neck neutral and back flat.',
    ],
  ),
  SeedExercise(
    name: 'Dumbbell Front Raise',
    primary: Muscle.frontDelts,
    category: MuscleCategory.shoulders,
    equipment: Equipment.dumbbell,
    prep: 'Stand with dumbbells resting against the front of your thighs, palms facing you.',
    steps: [
      'Raise one or both dumbbells straight in front to shoulder height.',
      'Pause briefly at the top.',
      'Lower under control.',
    ],
    tips: [
      'Avoid using momentum from the hips.',
      'Keep a slight bend in the elbow.',
    ],
  ),
  SeedExercise(
    name: 'Barbell Upright Row',
    primary: Muscle.sideDelts,
    category: MuscleCategory.shoulders,
    equipment: Equipment.barbell,
    secondary: [Muscle.traps, Muscle.biceps],
    prep: 'Hold a barbell with a shoulder-width overhand grip, resting against your thighs.',
    steps: [
      'Pull the bar up along your body toward the collarbone.',
      'Lead with the elbows, keeping them above the wrists.',
      'Lower under control.',
    ],
    tips: [
      'Do not pull above chest height if the shoulders pinch.',
      'Keep the bar close to your torso.',
    ],
  ),

  // ─────────────────────────── ARMS ───────────────────────────
  SeedExercise(
    name: 'Barbell Curl',
    primary: Muscle.biceps,
    category: MuscleCategory.arms,
    equipment: Equipment.barbell,
    secondary: [Muscle.forearms],
    prep: 'Stand holding a barbell with a shoulder-width underhand grip, arms extended.',
    steps: [
      'Curl the bar up toward your shoulders, elbows pinned.',
      'Squeeze the biceps at the top.',
      'Lower slowly to full extension.',
    ],
    tips: [
      'Keep the elbows still — do not let them drift forward.',
      'Avoid swinging the torso.',
    ],
  ),
  SeedExercise(
    name: 'Dumbbell Curl',
    primary: Muscle.biceps,
    category: MuscleCategory.arms,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.forearms],
    prep: 'Stand or sit with a dumbbell in each hand, arms extended, palms facing in.',
    steps: [
      'Curl one dumbbell up, rotating the palm to face up.',
      'Squeeze at the top.',
      'Lower under control and repeat on the other side.',
    ],
    tips: [
      'Keep the upper arm stationary.',
      'Supinate fully for peak contraction.',
    ],
  ),
  SeedExercise(
    name: 'Hammer Curl',
    primary: Muscle.biceps,
    category: MuscleCategory.arms,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.forearms],
    prep: 'Stand with dumbbells at your sides, palms facing each other (neutral grip).',
    steps: [
      'Curl the dumbbells up keeping the neutral grip.',
      'Squeeze at the top.',
      'Lower under control.',
    ],
    tips: [
      'Targets the brachialis and forearms.',
      'Keep the elbows tucked to your sides.',
    ],
  ),
  SeedExercise(
    name: 'Preacher Curl',
    primary: Muscle.biceps,
    category: MuscleCategory.arms,
    equipment: Equipment.machine,
    prep: 'Sit at the preacher bench with the backs of your upper arms flat on the pad.',
    steps: [
      'Curl the handle up toward your shoulders.',
      'Squeeze hard at the top.',
      'Lower slowly until the arms are nearly straight.',
    ],
    tips: [
      'Do not bounce out of the bottom position.',
      'Keep the armpits pressed into the pad.',
    ],
  ),
  SeedExercise(
    name: 'Triceps Pushdown',
    primary: Muscle.triceps,
    category: MuscleCategory.arms,
    equipment: Equipment.cable,
    prep: 'Set a high pulley with a bar or rope; stand tall with elbows tucked at your sides.',
    steps: [
      'Push the attachment down until the arms are fully extended.',
      'Squeeze the triceps at the bottom.',
      'Return under control to ~90° at the elbow.',
    ],
    tips: [
      'Keep the elbows pinned — only the forearms move.',
      'Spread a rope apart at the bottom for extra contraction.',
    ],
  ),
  SeedExercise(
    name: 'Overhead Triceps Extension',
    primary: Muscle.triceps,
    category: MuscleCategory.arms,
    equipment: Equipment.dumbbell,
    prep: 'Hold a single dumbbell overhead with both hands, arms extended.',
    steps: [
      'Lower the dumbbell behind your head by bending the elbows.',
      'Stop at a comfortable stretch.',
      'Extend back to the top, squeezing the triceps.',
    ],
    tips: [
      'Keep the elbows pointing forward, not flaring out.',
      'Move only at the elbow joint.',
    ],
  ),
  SeedExercise(
    name: 'Skull Crusher',
    primary: Muscle.triceps,
    category: MuscleCategory.arms,
    equipment: Equipment.barbell,
    prep: 'Lie on a flat bench holding an EZ-bar over your chest with a narrow grip.',
    steps: [
      'Bend the elbows to lower the bar toward your forehead.',
      'Keep the upper arms vertical.',
      'Extend back up to lockout.',
    ],
    tips: [
      'Lower toward the top of the head for constant tension.',
      'Control the descent — no bouncing off the skull.',
    ],
  ),
  SeedExercise(
    name: 'Close-Grip Bench Press',
    primary: Muscle.triceps,
    category: MuscleCategory.arms,
    equipment: Equipment.barbell,
    secondary: [Muscle.chest, Muscle.frontDelts],
    prep: 'Lie on a flat bench and grip the bar about shoulder-width apart.',
    steps: [
      'Unrack and lower the bar to the lower chest, elbows tucked.',
      'Press back up, driving through the triceps.',
      'Lock out at the top.',
    ],
    tips: [
      'Keep the elbows close to the body.',
      'Do not grip so narrow that the wrists hurt.',
    ],
  ),
  SeedExercise(
    name: 'Bench Dip',
    primary: Muscle.triceps,
    category: MuscleCategory.arms,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.frontDelts, Muscle.chest],
    prep: 'Sit on the edge of a bench, hands beside your hips, and slide your hips off the edge.',
    steps: [
      'Lower your hips by bending the elbows to ~90°.',
      'Keep the back close to the bench.',
      'Press back up to full extension.',
    ],
    tips: [
      'Extend the legs to make it harder.',
      'Avoid shrugging the shoulders up.',
    ],
  ),
  SeedExercise(
    name: 'Wrist Curl',
    primary: Muscle.forearms,
    category: MuscleCategory.arms,
    equipment: Equipment.dumbbell,
    prep: 'Sit with forearms resting on your thighs, wrists just past the knees, palms up.',
    steps: [
      'Let the dumbbells roll down toward your fingertips.',
      'Curl them back up by flexing the wrists.',
      'Squeeze at the top.',
    ],
    tips: [
      'Use a slow, controlled tempo.',
      'Keep the forearms glued to the thighs.',
    ],
  ),

  // ─────────────────────────── LEGS ───────────────────────────
  SeedExercise(
    name: 'Back Squat',
    primary: Muscle.quads,
    category: MuscleCategory.legs,
    equipment: Equipment.barbell,
    secondary: [Muscle.glutes, Muscle.hamstrings, Muscle.lowerBack],
    prep: 'Set the bar on your upper traps, unrack, and step back into a shoulder-width stance.',
    steps: [
      'Brace the core and break at the hips and knees together.',
      'Descend until the hip crease is below the knee.',
      'Drive through the whole foot to stand back up.',
    ],
    tips: [
      'Keep the chest up and knees tracking over the toes.',
      'Take a big breath and brace before each rep.',
    ],
  ),
  SeedExercise(
    name: 'Front Squat',
    primary: Muscle.quads,
    category: MuscleCategory.legs,
    equipment: Equipment.barbell,
    secondary: [Muscle.glutes, Muscle.abs],
    prep: 'Rack the bar across the front delts with elbows high, feet shoulder-width.',
    steps: [
      'Keep the torso upright and descend into the squat.',
      'Reach depth with the elbows staying high.',
      'Drive up through the mid-foot.',
    ],
    tips: [
      'Elbows dropping causes the bar to roll forward.',
      'Emphasizes the quads more than a back squat.',
    ],
  ),
  SeedExercise(
    name: 'Leg Press',
    primary: Muscle.quads,
    category: MuscleCategory.legs,
    equipment: Equipment.machine,
    secondary: [Muscle.glutes, Muscle.hamstrings],
    prep: 'Sit in the machine with feet shoulder-width on the platform, back flat against the pad.',
    steps: [
      'Release the safeties and lower the platform toward your chest.',
      'Stop when the knees reach ~90°.',
      'Press back up without locking the knees.',
    ],
    tips: [
      'Keep the lower back pressed into the seat.',
      'A higher foot placement shifts load to the glutes/hams.',
    ],
  ),
  SeedExercise(
    name: 'Romanian Deadlift',
    primary: Muscle.hamstrings,
    category: MuscleCategory.legs,
    equipment: Equipment.barbell,
    secondary: [Muscle.glutes, Muscle.lowerBack],
    prep: 'Stand holding a barbell at hip height with a shoulder-width grip, knees softly bent.',
    steps: [
      'Push the hips back, lowering the bar along the thighs.',
      'Descend until you feel a strong hamstring stretch.',
      'Drive the hips forward to return to standing.',
    ],
    tips: [
      'Keep the bar close and the back flat.',
      'The knees stay mostly fixed — this is a hip hinge.',
    ],
  ),
  SeedExercise(
    name: 'Leg Extension',
    primary: Muscle.quads,
    category: MuscleCategory.legs,
    equipment: Equipment.machine,
    prep: 'Sit with your shins behind the pad and knees aligned with the machine’s pivot.',
    steps: [
      'Extend the knees to raise the pad until the legs are straight.',
      'Squeeze the quads at the top.',
      'Lower under control.',
    ],
    tips: [
      'Pause at the top for extra contraction.',
      'Avoid slamming the stack down.',
    ],
  ),
  SeedExercise(
    name: 'Lying Leg Curl',
    primary: Muscle.hamstrings,
    category: MuscleCategory.legs,
    equipment: Equipment.machine,
    secondary: [Muscle.calves],
    prep: 'Lie face down with the pad resting just above the heels, hips flat on the bench.',
    steps: [
      'Curl the heels toward the glutes.',
      'Squeeze the hamstrings at the top.',
      'Lower slowly to full extension.',
    ],
    tips: [
      'Keep the hips pressed down throughout.',
      'Control the negative for hamstring growth.',
    ],
  ),
  SeedExercise(
    name: 'Walking Lunge',
    primary: Muscle.quads,
    category: MuscleCategory.legs,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.glutes, Muscle.hamstrings],
    prep: 'Stand tall holding a dumbbell in each hand at your sides.',
    steps: [
      'Step forward and lower until both knees are ~90°.',
      'Drive through the front heel to stand.',
      'Step through into the next lunge.',
    ],
    tips: [
      'Keep the torso upright and core braced.',
      'Take a long enough stride to protect the front knee.',
    ],
  ),
  SeedExercise(
    name: 'Bulgarian Split Squat',
    primary: Muscle.quads,
    category: MuscleCategory.legs,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.glutes, Muscle.hamstrings],
    prep: 'Place the top of your rear foot on a bench, front foot a stride ahead, dumbbells in hand.',
    steps: [
      'Lower straight down until the front thigh is parallel.',
      'Keep most of the weight on the front leg.',
      'Drive up through the front heel.',
    ],
    tips: [
      'Lean the torso slightly forward to hit the glutes.',
      'Find a stable rear-foot position first.',
    ],
  ),
  SeedExercise(
    name: 'Hip Thrust',
    primary: Muscle.glutes,
    category: MuscleCategory.legs,
    equipment: Equipment.barbell,
    secondary: [Muscle.hamstrings],
    prep: 'Sit with your upper back against a bench and roll a padded barbell over your hips.',
    steps: [
      'Plant the feet and drive the hips up to full extension.',
      'Squeeze the glutes hard at the top.',
      'Lower under control.',
    ],
    tips: [
      'Keep the chin tucked and ribs down at the top.',
      'Finish with the shins vertical.',
    ],
  ),
  SeedExercise(
    name: 'Goblet Squat',
    primary: Muscle.quads,
    category: MuscleCategory.legs,
    equipment: Equipment.dumbbell,
    secondary: [Muscle.glutes],
    prep: 'Hold a single dumbbell vertically against your chest with both hands.',
    steps: [
      'Squat down between your legs, elbows inside the knees.',
      'Reach a comfortable depth with the chest tall.',
      'Drive back up through the mid-foot.',
    ],
    tips: [
      'A great pattern to groove squat mechanics.',
      'Keep the heels planted throughout.',
    ],
  ),
  SeedExercise(
    name: 'Standing Calf Raise',
    primary: Muscle.calves,
    category: MuscleCategory.legs,
    equipment: Equipment.machine,
    prep: 'Position the shoulders under the pads with the balls of your feet on the platform.',
    steps: [
      'Rise onto your toes as high as possible.',
      'Squeeze the calves at the top.',
      'Lower slowly to a deep stretch below the platform.',
    ],
    tips: [
      'Pause at both the top and bottom.',
      'Do not bounce out of the stretch.',
    ],
  ),

  // ─────────────────────────── CORE ───────────────────────────
  SeedExercise(
    name: 'Plank',
    primary: Muscle.abs,
    category: MuscleCategory.core,
    equipment: Equipment.bodyweight,
    tracking: TrackingType.timed,
    secondary: [Muscle.obliques],
    prep: 'Rest on your forearms and toes with elbows under the shoulders, body in a straight line.',
    steps: [
      'Brace the abs and squeeze the glutes.',
      'Hold the position without letting the hips sag or pike.',
      'Breathe steadily for the target duration.',
    ],
    tips: [
      'Think about pulling the elbows toward the toes.',
      'Keep the neck long and gaze at the floor.',
    ],
  ),
  SeedExercise(
    name: 'Hanging Leg Raise',
    primary: Muscle.abs,
    category: MuscleCategory.core,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.obliques, Muscle.forearms],
    prep: 'Hang from a pull-up bar with arms extended and a slight hollow-body position.',
    steps: [
      'Raise the legs until the thighs pass parallel.',
      'Curl the pelvis up at the top.',
      'Lower slowly without swinging.',
    ],
    tips: [
      'Bend the knees to make it easier.',
      'Avoid using momentum — control the descent.',
    ],
  ),
  SeedExercise(
    name: 'Cable Crunch',
    primary: Muscle.abs,
    category: MuscleCategory.core,
    equipment: Equipment.cable,
    prep: 'Kneel below a high pulley with a rope, holding it beside your head.',
    steps: [
      'Crunch down by flexing the spine, bringing elbows toward thighs.',
      'Squeeze the abs at the bottom.',
      'Return under control.',
    ],
    tips: [
      'Keep the hips still — move only the spine.',
      'Round the back rather than hinging at the hips.',
    ],
  ),
  SeedExercise(
    name: 'Russian Twist',
    primary: Muscle.obliques,
    category: MuscleCategory.core,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.abs],
    prep: 'Sit on the floor leaning back ~45°, knees bent, holding a weight at your chest.',
    steps: [
      'Rotate the torso to tap the weight to one side.',
      'Return through the center.',
      'Rotate to the opposite side.',
    ],
    tips: [
      'Move from the ribcage, not just the arms.',
      'Lift the feet to increase the challenge.',
    ],
  ),
  SeedExercise(
    name: 'Ab Wheel Rollout',
    primary: Muscle.abs,
    category: MuscleCategory.core,
    equipment: Equipment.other,
    secondary: [Muscle.obliques, Muscle.lats],
    prep: 'Kneel holding an ab wheel under your shoulders, core braced.',
    steps: [
      'Roll the wheel forward, extending the body.',
      'Go as far as you can keep a flat back.',
      'Pull back to the start using the abs.',
    ],
    tips: [
      'Do not let the lower back arch.',
      'Shorten the range if you feel it in the spine.',
    ],
  ),
  SeedExercise(
    name: 'Bicycle Crunch',
    primary: Muscle.abs,
    category: MuscleCategory.core,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.obliques],
    prep: 'Lie on your back with hands beside your head and legs raised, knees bent.',
    steps: [
      'Bring one elbow toward the opposite knee while extending the other leg.',
      'Alternate sides in a pedaling motion.',
      'Keep the lower back pressed down.',
    ],
    tips: [
      'Move slowly and with control, not fast and sloppy.',
      'Do not pull on your neck.',
    ],
  ),

  // ────────────────────────── CARDIO ──────────────────────────
  SeedExercise(
    name: 'Treadmill Run',
    primary: Muscle.fullBody,
    category: MuscleCategory.cardio,
    equipment: Equipment.machine,
    secondary: [Muscle.quads, Muscle.calves, Muscle.hamstrings],
    prep: 'Set a comfortable starting speed and a light incline; stand tall on the belt.',
    steps: [
      'Begin with a brisk walk to warm up.',
      'Increase to your target running pace.',
      'Maintain an upright posture and relaxed arms.',
    ],
    tips: [
      'Land under your hips, not out in front.',
      'Use incline to add intensity without more speed.',
    ],
  ),
  SeedExercise(
    name: 'Rowing Machine',
    primary: Muscle.fullBody,
    category: MuscleCategory.cardio,
    equipment: Equipment.machine,
    secondary: [Muscle.lats, Muscle.quads, Muscle.biceps],
    prep: 'Strap in your feet, grab the handle, and start compressed at the catch position.',
    steps: [
      'Drive with the legs first, then swing the torso back.',
      'Finish by pulling the handle to the lower ribs.',
      'Reverse the order to return to the catch.',
    ],
    tips: [
      'Power comes ~60% from the legs.',
      'Keep the stroke smooth, not rushed.',
    ],
  ),
  SeedExercise(
    name: 'Stationary Bike',
    primary: Muscle.fullBody,
    category: MuscleCategory.cardio,
    equipment: Equipment.machine,
    secondary: [Muscle.quads, Muscle.hamstrings, Muscle.calves],
    prep: 'Adjust the seat so the knee is slightly bent at the bottom of the pedal stroke.',
    steps: [
      'Start pedaling at an easy resistance to warm up.',
      'Increase resistance or cadence to your target effort.',
      'Keep a steady rhythm.',
    ],
    tips: [
      'Avoid rocking the hips side to side.',
      'Push and pull through the full pedal circle.',
    ],
  ),
  SeedExercise(
    name: 'Jump Rope',
    primary: Muscle.fullBody,
    category: MuscleCategory.cardio,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.calves, Muscle.forearms],
    prep: 'Hold the handles at hip height with the rope behind your heels.',
    steps: [
      'Turn the rope with the wrists and jump as it passes under.',
      'Keep the jumps low and light.',
      'Maintain a steady tempo.',
    ],
    tips: [
      'Stay on the balls of your feet.',
      'Keep the elbows close to the body.',
    ],
  ),
  SeedExercise(
    name: 'Burpee',
    primary: Muscle.fullBody,
    category: MuscleCategory.cardio,
    equipment: Equipment.bodyweight,
    secondary: [Muscle.chest, Muscle.quads, Muscle.abs],
    prep: 'Stand with feet shoulder-width apart, ready to drop to the floor.',
    steps: [
      'Squat down and place your hands on the floor.',
      'Kick the feet back into a push-up, then return them.',
      'Jump up explosively with the arms overhead.',
    ],
    tips: [
      'Add a push-up at the bottom for more challenge.',
      'Land softly with bent knees.',
    ],
  ),
];
