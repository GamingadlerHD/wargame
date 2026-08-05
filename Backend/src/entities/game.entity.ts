import {
  Column,
  Entity,
  JoinColumn,
  ManyToOne,
  OneToMany,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Mode } from './mode.entity';
import { Territory } from './territory.entity';
import { Player } from './player.entity';

@Entity('games')
export class Game {
  @PrimaryGeneratedColumn()
  id: number;

  @ManyToOne(() => Mode, (mode) => mode.games)
  @JoinColumn({ name: 'modeId' })
  mode: Mode;

  @Column()
  modeId: number;

  @OneToMany(() => Territory, (territory) => territory.game)
  territories: Territory[];

  @OneToMany(() => Player, (player) => player.game)
  players: Player[];
}
