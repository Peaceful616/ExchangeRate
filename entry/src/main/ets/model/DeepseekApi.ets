import http from '@ohos.net.http';

export interface ChatMessage {
  id: string;
  role: 'user' | 'assistant';
  content: string;
  timestamp: number;
}

interface Usage {
  prompt_tokens: number;
  completion_tokens: number;
  total_tokens: number;
}

interface Message {
  role: string;
  content: string;
}

interface Choice {
  index: number;
  message: Message;
  finish_reason: string;
}

export interface ChatResponse {
  id: string;
  object: string;
  created: number;
  model: string;
  choices: Array<Choice>;
  usage: Usage;
}

export interface CountryInfo {
  name: string;
  capital?: string;
  population?: number;
  area?: number;
  currency: string;
  language?: string;
  timezone?: string;
  description: string;
}

export interface NewsItem {
  title: string;
  source: string;
  date: string;
  summary: string;
}

interface ChatRequestMessage {
  role: string;
  content: string;
}

// JSON 解析结果的类型定义
interface ParsedCountryInfo {
  name?: string;
  capital?: string;
  population?: number;
  area?: number;
  language?: string;
  timezone?: string;
  description?: string;
}

export class DeepSeekApi {
  // DeepSeek API配置
  private static apiKey: string = ''; // 请在设置中配置你的 DeepSeek API Key
  private static readonly BASE_URL: string = 'https://api.deepseek.com';
  private static readonly MODEL: string = 'deepseek-chat';

  // 缓存
  private static conversationCache: Record<string, ChatMessage[]> = {};

  // 检查是否有API Key
  static hasApiKey(): boolean {
    return DeepSeekApi.apiKey.length > 0;
  }

  // 获取国家基础信息
  static async getCountryInfo(countryName: string, currencyCode: string): Promise<CountryInfo> {
    if (!DeepSeekApi.hasApiKey()) {
      console.error('未配置DeepSeek API Key');
      // 兜底返回基础信息
      return {
        name: countryName,
        currency: currencyCode,
        description: '请配置有效的DeepSeek API Key以获取详细国家信息'
      };
    }

    try {
      console.log(`通过AI获取${countryName}的国家信息...`);

      const prompt: string = `请提供关于${countryName}（货币代码：${currencyCode}）的真实准确信息。请确保信息的准确性和时效性。

请包括以下信息：
1. 首都
2. 人口数量（最新数据）
3. 国土面积
4. 官方语言
5. 时区
6. 简要的国家介绍

请以JSON格式返回，确保所有信息都是真实准确的。`;

      const response: ChatResponse | null = await DeepSeekApi.sendChatRequest(
        prompt,
        undefined,
        '你是一个专业的国家信息提供者，请提供准确、最新、真实的信息。'
      );

      if (response && response.choices && response.choices.length > 0) {
        const content: string = response.choices[0].message.content;
        console.log('AI返回的国家信息:', content);

        // 解析AI返回的信息
        return DeepSeekApi.parseCountryInfo(content, countryName, currencyCode);
      }

      console.error('AI未返回有效信息');
      // 兜底返回基础信息
      return {
        name: countryName,
        currency: currencyCode,
        description: 'AI未返回有效国家信息'
      };

    } catch (error) {
      console.error('获取国家信息失败:', JSON.stringify(error));
      // 所有异常都兜底，不再抛出
      return {
        name: countryName,
        currency: currencyCode,
        description: `获取国家信息失败: ${error instanceof Error ? error.message : '未知错误'}`
      };
    }
  }

  // 解析国家信息
  private static parseCountryInfo(content: string, countryName: string, currencyCode: string): CountryInfo {
    try {
      // 尝试解析JSON
      const jsonMatch: RegExpMatchArray | null = content.match(/\{[\s\S]*\}/);
      if (jsonMatch && jsonMatch[0]) {
        const parsed: ParsedCountryInfo = JSON.parse(jsonMatch[0]);
        return {
          name: parsed.name || countryName,
          capital: parsed.capital,
          population: parsed.population,
          area: parsed.area,
          currency: currencyCode,
          language: parsed.language,
          timezone: parsed.timezone,
          description: parsed.description || content
        };
      }

      // 如果无法解析JSON，使用原始内容
      return {
        name: countryName,
        currency: currencyCode,
        description: content
      };

    } catch (parseError) {
      console.error('解析国家信息失败:', parseError);
      return {
        name: countryName,
        currency: currencyCode,
        description: `解析失败: ${parseError instanceof Error ? parseError.message : '未知错误'}`
      };
    }
  }

  // 获取国家新闻
  static async getCountryNews(countryName: string): Promise<Array<NewsItem>> {
    if (!DeepSeekApi.hasApiKey()) {
      throw new Error('未配置DeepSeek API Key');
    }

    try {
      console.log(`通过AI获取${countryName}的最新新闻...`);

      const prompt: string = `请提供${countryName}最近一个月内的重要新闻。请确保新闻的真实性和时效性。

要求：
1. 每条新闻包括：标题、来源、日期、简要摘要
2. 新闻内容要准确、客观
3. 优先选择经济、金融、政治相关的重要新闻
4. 提供3-5条最新新闻

请以JSON数组格式返回。`;

      const response: ChatResponse | null = await DeepSeekApi.sendChatRequest(
        prompt,
        undefined,
        '你是一个专业的新闻编辑，请提供最新、最准确、最重要的新闻信息。'
      );

      if (response && response.choices && response.choices.length > 0) {
        const content: string = response.choices[0].message.content;
        console.log('AI返回的新闻:', content);

        return DeepSeekApi.parseNews(content);
      }

      throw new Error('AI未返回有效新闻');

    } catch (error) {
      console.error('获取新闻失败:', JSON.stringify(error));
      throw new Error(`无法获取${countryName}的最新新闻`);
    }
  }

  // 解析新闻
  private static parseNews(content: string): Array<NewsItem> {
    try {
      // 尝试解析JSON数组
      const jsonMatch: RegExpMatchArray | null = content.match(/\[[\s\S]*\]/);
      if (jsonMatch && jsonMatch[0]) {
        const newsItems: NewsItem[] = JSON.parse(jsonMatch[0]);
        return newsItems;
      }

      // 如果无法解析JSON，返回空数组
      return [];

    } catch (parseError) {
      console.error('解析新闻失败:', parseError);
      return [];
    }
  }

  // 发送聊天请求
  static async sendChatRequest(
    prompt: string,
    conversationId?: string,
    systemPrompt?: string
  ): Promise<ChatResponse | null> {
    if (!DeepSeekApi.hasApiKey()) {
      throw new Error('未配置DeepSeek API Key');
    }

    const httpRequest = http.createHttp();

    try {
      const messages: Array<ChatRequestMessage> = [];

      // 添加系统提示
      if (systemPrompt) {
        const systemMessage: ChatRequestMessage = {
          role: 'system',
          content: systemPrompt
        };
        messages.push(systemMessage);
      }

      // 添加上下文（如果有对话ID）
      if (conversationId && DeepSeekApi.conversationCache[conversationId]) {
        const cachedMessages: ChatMessage[] = DeepSeekApi.conversationCache[conversationId];
        // 只取最近10条消息防止token超限
        const recentMessages: ChatMessage[] = cachedMessages.slice(-10);
        recentMessages.forEach((msg: ChatMessage) => {
          const chatRequestMessage: ChatRequestMessage = {
            role: msg.role,
            content: msg.content
          };
          messages.push(chatRequestMessage);
        });
      }

      // 添加用户消息
      const userMessage: ChatRequestMessage = {
        role: 'user',
        content: prompt
      };
      messages.push(userMessage);

      console.log('发送AI请求，消息数量:', messages.length);

      const response = await httpRequest.request(
        `${DeepSeekApi.BASE_URL}/v1/chat/completions`,
        {
          method: http.RequestMethod.POST,
          connectTimeout: 30000,
          readTimeout: 30000,
          header: {
            'Content-Type': 'application/json',
            'Authorization': `Bearer ${DeepSeekApi.apiKey}`,
            'Accept': 'application/json',
            'User-Agent': 'ExchangeRateApp/1.0'
          },
          extraData: JSON.stringify({
            model: DeepSeekApi.MODEL,
            messages: messages,
            max_tokens: 2000,
            temperature: 0.7,
            stream: false
          })
        }
      );

      console.log('AI响应状态码:', response.responseCode);

      if (response.responseCode === 200) {
        const responseData: string = response.result?.toString() || '{}';
        const data: ChatResponse = JSON.parse(responseData) as ChatResponse;
        console.log('AI响应token使用:', data.usage);
        return data;
      } else if (response.responseCode === 401) {
        throw new Error('API Key无效或已过期');
      } else if (response.responseCode === 429) {
        throw new Error('请求频率过高，请稍后重试');
      } else {
        console.error('AI API请求失败:', response.responseCode, response.result?.toString());
        throw new Error(`AI服务暂时不可用 (${response.responseCode})`);
      }

    } catch (error) {
      console.error('发送聊天请求失败:', JSON.stringify(error));
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('网络请求异常');
      }
    } finally {
      httpRequest.destroy();
    }
  }

  // 继续对话
  static async continueConversation(
    conversationId: string,
    userMessage: string
  ): Promise<string> {
    if (!DeepSeekApi.hasApiKey()) {
      return '请先在设置中配置DeepSeek API Key以使用AI助手功能。';
    }

    try {
      // 初始化对话记录
      if (!DeepSeekApi.conversationCache[conversationId]) {
        DeepSeekApi.conversationCache[conversationId] = [];
      }

      // 添加用户消息到历史
      const newChatMessage: ChatMessage = {
        id: Date.now().toString(),
        role: 'user',
        content: userMessage,
        timestamp: Date.now()
      };
      DeepSeekApi.conversationCache[conversationId].push(newChatMessage);

      // 发送请求
      const response: ChatResponse | null = await DeepSeekApi.sendChatRequest(
        userMessage,
        conversationId,
        '你是一个专业的汇率和货币知识助手，请用专业、准确、最新的信息回答用户的问题。'
      );

      if (response && response.choices && response.choices.length > 0) {
        const assistantMessage: string = response.choices[0].message.content;

        // 添加助手回复到历史
        const assistantChatMessage: ChatMessage = {
          id: response.id,
          role: 'assistant',
          content: assistantMessage,
          timestamp: Date.now()
        };
        DeepSeekApi.conversationCache[conversationId].push(assistantChatMessage);

        return assistantMessage;
      }

      throw new Error('AI未返回有效回复');

    } catch (error) {
      console.error('继续对话失败:', JSON.stringify(error));
      if (error instanceof Error) {
        return `抱歉，暂时无法回答您的问题：${error.message}`;
      }
      return '抱歉，我暂时无法回答您的问题。请稍后重试。';
    }
  }

  // 获取汇率相关问题回答
  static async getRateAnswer(
    question: string,
    currencyCode?: string,
    country?: string,
    currentRate?: number
  ): Promise<string> {
    if (!DeepSeekApi.hasApiKey()) {
      throw new Error('未配置DeepSeek API Key');
    }

    try {
      let prompt: string = question;

      if (currencyCode) {
        let context: string = `关于${currencyCode}（${country || '该货币'}）`;
        if (currentRate !== undefined) {
          context += `，当前汇率为1 CNY = ${currentRate} ${currencyCode}`;
        }
        prompt = `${context}：${question}`;
      }

      const response: ChatResponse | null = await DeepSeekApi.sendChatRequest(
        prompt,
        undefined,
        '你是一个专业的汇率分析师和货币专家，请基于最新、最准确的数据和信息回答用户的问题。'
      );

      if (response && response.choices && response.choices.length > 0) {
        return response.choices[0].message.content;
      }

      throw new Error('AI未返回有效回答');

    } catch (error) {
      console.error('获取汇率回答失败:', JSON.stringify(error));
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取汇率回答失败');
      }
    }
  }

  // 清空对话历史
  static clearConversation(conversationId: string): void {
    if (DeepSeekApi.conversationCache[conversationId]) {
      DeepSeekApi.conversationCache[conversationId] = [];
    }
  }

  // 清空所有对话历史
  static clearAllConversations(): void {
    DeepSeekApi.conversationCache = {};
  }

  // 设置API Key
  static setApiKey(apiKey: string): void {
    DeepSeekApi.apiKey = apiKey.trim();
    console.log('API Key已设置');
  }
}
