import { IsInt, Min } from 'class-validator';

export class CreateBuildTaskDto {
  @IsInt()
  @Min(1)
  territoryId: number;

  @IsInt()
  @Min(1)
  troopBuildDetailsId: number;
}
