import {
  Column,
  Entity,
  JoinColumn,
  ManyToOne,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Game } from './game.entity';
import { Player } from './player.entity';

@Entity('territories')
export class Territory {
  @PrimaryGeneratedColumn()
  id: number;

  @ManyToOne(() => Game, (game) => game.territories)
  @JoinColumn({ name: 'gameId' })
  game: Game;

  @Column()
  gameId: number;

  @ManyToOne(() => Player, (player) => player.territories)
  @JoinColumn({ name: 'ownerId' })
  owner: Player;

  @Column()
  ownerId: number;
}
