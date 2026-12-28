package app.koeshelf.testext;

import eu.kanade.tachiyomi.source.model.*;
import eu.kanade.tachiyomi.source.online.HttpSource;
import java.util.*;
import okhttp3.*;
import org.json.*;

/** «Тест»: источник читает каталог с сайта test_site.py. Нужен только для проверки цепочки расширений. */
@SuppressWarnings("deprecation")
public class TestSource extends HttpSource {
  @Override public String getName() { return "Тест источник"; }
  @Override public String getLang() { return "ru"; }
  @Override public String getBaseUrl() { return "http://127.0.0.1:45680"; }
  @Override public boolean getSupportsLatest() { return true; }

  private Request get(String path) {
    return new Request.Builder().url(getBaseUrl() + path).headers(getHeaders()).build();
  }

  private JSONObject json(Response r) {
    try { return new JSONObject(r.body().string()); } catch (Exception e) { throw new RuntimeException(e); }
  }

  private MangasPage list(Response r) {
    try {
      JSONObject o = json(r);
      JSONArray a = o.getJSONArray("items");
      List<SManga> out = new ArrayList<>();
      for (int i = 0; i < a.length(); i++) out.add(manga(a.getJSONObject(i)));
      return new MangasPage(out, o.getBoolean("next"));
    } catch (JSONException e) { throw new RuntimeException(e); }
  }

  private SManga manga(JSONObject m) throws JSONException {
    SManga s = SManga.Companion.create();
    s.setUrl("/manga/" + m.getInt("id"));
    s.setTitle(m.getString("title"));
    s.setThumbnail_url(getBaseUrl() + "/cover/" + m.getInt("id") + ".png");
    s.setDescription(m.optString("about"));
    s.setAuthor("Тест автор");
    s.setGenre("Тест, Комедия");
    s.setStatus(1);
    return s;
  }

  @Override protected Request popularMangaRequest(int page) { return get("/list?sort=popular&page=" + page); }
  @Override protected MangasPage popularMangaParse(Response r) { return list(r); }
  @Override protected Request latestUpdatesRequest(int page) { return get("/list?sort=latest&page=" + page); }
  @Override protected MangasPage latestUpdatesParse(Response r) { return list(r); }

  @Override protected Request searchMangaRequest(int page, String query, FilterList filters) {
    HttpUrl.Builder u = HttpUrl.parse(getBaseUrl() + "/list").newBuilder()
        .addQueryParameter("q", query).addQueryParameter("page", "" + page);
    for (Filter<?> f : filters) {
      if (f instanceof Finished && ((Finished) f).getState()) u.addQueryParameter("done", "1");
      if (f instanceof Kind) u.addQueryParameter("kind", "" + ((Kind) f).getState());
      if (f instanceof Order && ((Order) f).getState() != null)
        u.addQueryParameter("order", ((Order) f).getState().getIndex() + "" + ((Order) f).getState().getAscending());
      if (f instanceof Genres) for (Object g : ((Genres) f).getState())
        if (((Genre) g).getState() != 0) u.addQueryParameter("genre", ((Genre) g).getName() + ((Genre) g).getState());
    }
    return new Request.Builder().url(u.build()).headers(getHeaders()).build();
  }
  @Override protected MangasPage searchMangaParse(Response r) { return list(r); }

  @Override protected SManga mangaDetailsParse(Response r) {
    try { return manga(json(r)); } catch (JSONException e) { throw new RuntimeException(e); }
  }

  @Override protected List<SChapter> chapterListParse(Response r) {
    try {
      JSONArray a = json(r).getJSONArray("chapters");
      List<SChapter> out = new ArrayList<>();
      for (int i = 0; i < a.length(); i++) {
        JSONObject c = a.getJSONObject(i);
        SChapter s = SChapter.Companion.create();
        s.setUrl(c.getString("url"));
        s.setName(c.getString("name"));
        s.setChapter_number((float) c.getDouble("n"));
        s.setScanlator("Тест команда");
        s.setDate_upload(1767000000000L);
        out.add(s);
      }
      return out;
    } catch (JSONException e) { throw new RuntimeException(e); }
  }

  @Override protected List<Page> pageListParse(Response r) {
    try {
      JSONArray a = json(r).getJSONArray("pages");
      List<Page> out = new ArrayList<>();
      for (int i = 0; i < a.length(); i++) out.add(new Page(i, "", getBaseUrl() + a.getString(i), null));
      return out;
    } catch (JSONException e) { throw new RuntimeException(e); }
  }
  @Override protected String imageUrlParse(Response r) { return ""; }

  static class Finished extends Filter.CheckBox { Finished() { super("Только законченные", false); } }
  static class Kind extends Filter.Select<String> {
    Kind() { super("Вид", new String[] {"Любой", "Манга", "Манхва"}, 0); }
  }
  static class Order extends Filter.Sort { Order() { super("Порядок", new String[] {"Имя", "Дата"}, null); } }
  static class Genre extends Filter.TriState { Genre(String n) { super(n, 0); } }
  static class Genres extends Filter.Group<Genre> {
    Genres() { super("Жанры", Arrays.asList(new Genre("Комедия"), new Genre("Драма"))); }
  }
  @Override public FilterList getFilterList() {
    return new FilterList(Arrays.asList(new Finished(), new Kind(), new Order(), new Genres()));
  }
}
