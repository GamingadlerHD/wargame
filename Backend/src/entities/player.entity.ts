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
import { User } from 'src/users/entities/user.entity';
import { Game } from './game.entity';

@Entity('players')
export class Player {
  @PrimaryGeneratedColumn()
  id: number;

  @OneToMany(() => Territory, (territory) => territory.owner)
  territories: Territory[];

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
