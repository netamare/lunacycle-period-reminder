import { IsOptional, IsString } from 'class-validator';

export class MessageDto {
  @IsString()
  message!: string;

  @IsOptional()
  @IsString()
  selectedOption?: string;
}
