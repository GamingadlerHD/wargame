import {
  Column,
  Entity,
  JoinColumn,
  ManyToOne,
  OneToMany,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Territory } from './territory.entity';
import { User } from 'src/users/entities/user.entity';
import { Game } from './game.entity';
import { Troop } from './troop.entity';

@Entity('players')
export class Player {
  @PrimaryGeneratedColumn()
  id: number;

  @Column()
  country: string;

  @OneToMany(() => Territory, (territory) => territory.owner)
  territories: Territory[];

  @OneToMany(() => Troop, (troop) => troop.player)
  troops: Troop[];

  @ManyToOne(() => User, (user) => user.players)
  @JoinColumn({ name: 'userId' })
  user: User;

  @Column()
  userId: number;

  @ManyToOne(() => Game, (game) => game.players)
  @JoinColumn({ name: 'gameId' })
  game: Game;

  @Column()
  gameId: number;
}
