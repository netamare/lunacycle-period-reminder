import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../auth/current-user.decorator';
import { SupabaseAuthGuard } from '../auth/supabase-auth.guard';
import { PeriodSupportService } from './services/period-support.service';
import { CreateSessionDto } from './dto/create-session.dto';
import { MessageDto } from './dto/message.dto';
import { AnswerDto } from './dto/answer.dto';

@ApiTags('period-support')
@ApiBearerAuth()
@Controller('api/ai/period-support')
@UseGuards(SupabaseAuthGuard)
export class PeriodSupportController {
  constructor(private readonly service: PeriodSupportService) {}

  @Get('options')
  @ApiOperation({ summary: 'Get period support options' })
  async options() {
    return { success: true, data: this.service.options() };
  }

  @Get('summary')
  @ApiOperation({ summary: 'Get cycle summary' })
  async summary(@CurrentUser() user: { id: string }) {
    const data = await this.service.summary(user.id);
    return { success: true, data };
  }

  @Get('predictions')
  @ApiOperation({ summary: 'Get cycle predictions' })
  async predictions(@CurrentUser() user: { id: string }) {
    const data = await this.service.predictions(user.id);
    return { success: true, data };
  }

  @Get('patterns')
  @ApiOperation({ summary: 'Get detected patterns' })
  async patterns(@CurrentUser() user: { id: string }) {
    const data = await this.service.getPatterns(user.id);
    return { success: true, data };
  }

  @Post('sessions')
  @ApiOperation({ summary: 'Start a support session' })
  async createSession(@CurrentUser() user: { id: string }) {
    const data = await this.service.createSession(user.id);
    return { success: true, data };
  }

  @Get('sessions')
  @ApiOperation({ summary: 'List sessions' })
  async listSessions(@CurrentUser() user: { id: string }) {
    const data = await this.service.listSessions(user.id);
    return { success: true, data };
  }

  @Get('sessions/:sessionId')
  @ApiOperation({ summary: 'Get session' })
  async getSession(
    @CurrentUser() user: { id: string },
    @Param('sessionId') sessionId: string,
  ) {
    const data = await this.service.getSession(user.id, sessionId);
    return { success: true, data };
  }

  @Post('sessions/:sessionId/messages')
  @ApiOperation({ summary: 'Submit message' })
  async message(
    @CurrentUser() user: { id: string },
    @Param('sessionId') sessionId: string,
    @Body() dto: MessageDto,
  ) {
    return this.service.processMessage(
      user.id,
      sessionId,
      dto.message,
      dto.selectedOption,
    );
  }

  @Post('sessions/:sessionId/answers')
  @ApiOperation({ summary: 'Submit follow-up answer' })
  async answer(
    @CurrentUser() user: { id: string },
    @Param('sessionId') sessionId: string,
    @Body() dto: AnswerDto,
  ) {
    return this.service.submitAnswer(user.id, sessionId, dto.questionId, dto.answer);
  }

  @Delete('sessions/:sessionId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete session' })
  async deleteSession(
    @CurrentUser() user: { id: string },
    @Param('sessionId') sessionId: string,
  ) {
    await this.service.deleteSession(user.id, sessionId);
    return { success: true, message: 'Session deleted' };
  }
}
