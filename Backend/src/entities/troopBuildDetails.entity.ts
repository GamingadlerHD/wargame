import {
  Column,
  Entity,
  JoinColumn,
  ManyToMany,
  OneToOne,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Troop } from './troop.entity';
import { Mode } from './mode.entity';

@Entity('troopBuildDetails')
export class TroopBuildDetails {
  @PrimaryGeneratedColumn()
  id: number;

  @ManyToMany(() => Mode, (mode) => mode.availableTroops)
  availableModes: Mode[];

  @OneToOne(() => Troop, (troop) => troop.buildDetails)
  @JoinColumn({ name: 'troopId' })
  entity: Troop;

  @Column()
  troopId: number;

  @Column()
  health: number;

  @Column()
  buildTimeMS: number;

  @Column()
  attackPower: number;
}
