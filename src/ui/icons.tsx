import { BedDouble, BookOpen, BrushCleaning, CircleCheck, Droplet, Dumbbell, Flower2, Footprints, Languages, type LucideIcon, Music, PenLine, Timer } from 'lucide-react';

export const habitIcons: Record<string, LucideIcon> = {
  check: CircleCheck, timer: Timer, book: BookOpen, water: Droplet, gym: Dumbbell, run: Footprints, bed: BedDouble, calm: Flower2, skill: PenLine, lang: Languages, music: Music, clean: BrushCleaning,
};
export function HabitIcon({ icon, size = 18 }: { icon: string; size?: number }) {
  const I = habitIcons[icon] ?? CircleCheck;
  return <I size={size} />;
}
