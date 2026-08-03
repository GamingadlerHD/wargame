import { Column, Entity, PrimaryGeneratedColumn } from 'typeorm';
import { Role } from '../enums/role.enum';

@Entity('users')
export class User {
  @PrimaryGeneratedColumn()
  id: number;

  @Column({ unique: true })
  name: string;

  @Column({ unique: true })
  email: string;

  @Column()
  password: string;

  @Column({ type: 'enum', enum: Role, default: Role.User })
  role: Role;

  // --- Account activation fields ---

  @Column({ default: false })
  isActive: boolean;

  @Column({ type: 'varchar', length: 10, nullable: true })
  activationCode: string | null;

  @Column({ type: 'timestamp', nullable: true })
  codeGenerationTime: Date | null;
}