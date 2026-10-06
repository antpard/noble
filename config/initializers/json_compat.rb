# Active Support 8.1.3.1 passes JSON options as a positional hash, while the
# JSON 3 API accepts those options as keywords.
module NobleJsonCompat
  def parse(source, options = nil, **keywords)
    options = (options || {}).merge(keywords)
    options.delete(:escape)
    super(source, **options)
  end
end

JSON.singleton_class.prepend(NobleJsonCompat)
