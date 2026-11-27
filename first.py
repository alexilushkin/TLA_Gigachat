from gigachat import GigaChat
from gigachat.models import Chat, Messages, MessagesRole

AUTH_KEY = "MDFhMjE0YTktODAyZS03NjUzLWFhZDEtNThiZGEwYmM0YzdkOmZkMGFhZTM4LTVkMTktNDZhNC1iZjQ3LTlmNjU4YzdlZWY1YQ=="

with GigaChat(
    base_url="https://api.giga.chat/v1",
    credentials=AUTH_KEY,
    scope="GIGACHAT_API_PERS",
    verify_ssl_certs=False,
) as client:
    for model_id in ["GigaChat-3-Pro", "GigaChat-3-Lightning", "GigaChat-2-Max"]:
        try:
            resp = client.chat(
                Chat(
                    model=model_id,
                    messages=[Messages(role=MessagesRole.USER, content="Ответь одним словом: ок")],
                    max_tokens=10,
                )
            )
            print(f"{model_id} -> полная версия: {resp.model} | ответ: {resp.choices[0].message.content}")
        except Exception as e:
            print(f"{model_id} -> ошибка: {e}")