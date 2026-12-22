extern alias NaiveAlg;
extern alias CompleteAlg;
extern alias FastAlg;

using System.Diagnostics;
using System.Globalization;
using System.Text;
using System.Text.Json;
using Common;

internal class Program
{
    static readonly string[] Names = ["Naive", "Complete", "Fast"];
    static readonly Lock Sync = new();
    static readonly JsonSerializerOptions JsonOptions = new() { WriteIndented = true };

    // Exit code used by the worker when it stopped because of the time limit.
    const int RestartCode = 3;

    // When the running calculation started (0 = no calculation is running), used by the time limit.
    static long calculationStart = 0;

    static int Main(string[] args)
    {
        if (args.Length == 2 && args[0] == "--worker")
            return Worker(args[1]);

        Console.WriteLine("----- Benchmark of the secret santa algorithms -----");

        Console.Write("Name of the result file (leave empty for \"benchmark.csv\"): ");
        string csvPath = (Console.ReadLine() ?? "").Trim();
        if (csvPath == "")
            csvPath = "benchmark.csv";
        if (!csvPath.EndsWith(".csv"))
            csvPath += ".csv";
        csvPath = Path.GetFullPath(csvPath);
        string statePath = Path.ChangeExtension(csvPath, ".state.json");
        string configPath = Path.ChangeExtension(csvPath, ".config.txt");

        if (File.Exists(statePath) && MyToolBox.GetBool($"Found an unfinished benchmark in \"{statePath}\". Continue it? (Y/N): "))
        {
            State state = Load(statePath);
            Console.WriteLine("Continuing with these settings:");
            Console.WriteLine(state.Config.Describe());
        }
        else
        {
            if ((File.Exists(csvPath) || File.Exists(statePath)) && !MyToolBox.GetBool($"\"{csvPath}\" already exists and will be overwritten. Continue? (Y/N): "))
                return 0;
            State state = new() { Config = AskConfig() };
            File.WriteAllText(configPath, state.Config.Describe() + Environment.NewLine);
            Save(state, statePath);
            WriteCsv(state, csvPath);
        }

        bool paused = false;
        Console.CancelKeyPress += (_, e) =>
        {
            paused = true;
            e.Cancel = true;
        };

        Console.WriteLine("Press Ctrl+C at any time to pause.");
        Console.WriteLine();

        for (; ; )
        {
            int exitCode = StartWorker(csvPath, Load(statePath).Config.MaxMemoryGB);
            if (exitCode == 0 || paused)
                return exitCode;
            if (exitCode == RestartCode)
                continue;

            State state = Load(statePath);
            if (state.Current == null)
            {
                Console.WriteLine($"The measurements stopped unexpectedly (exit code {exitCode}).");
                return exitCode;
            }
            Console.WriteLine();
            SkipCurrent(state, "skipped: the program crashed (probably out of memory)", statePath, csvPath);
        }
    }

    // Starts this program again as a worker that does the measurements, and waits for it.
    static int StartWorker(string csvPath, double maxMemoryGB)
    {
        string path = Environment.ProcessPath ?? throw new InvalidOperationException("Could not find the program file.");
        ProcessStartInfo info = new(path) { UseShellExecute = false };
        if (Path.GetFileNameWithoutExtension(path) == "dotnet")
            info.ArgumentList.Add(typeof(Program).Assembly.Location);
        info.ArgumentList.Add("--worker");
        // Limit the memory of the worker, so running out gives an OutOfMemoryException before truly crashing.
        long limit = maxMemoryGB > 0
            ? (long)(maxMemoryGB * 1024 * 1024 * 1024)
            : AvailableMemory() / 2;
        info.Environment["DOTNET_GCHeapHardLimit"] = "0x" + limit.ToString("X");
        Console.WriteLine($"(Memory limit for the measurements: {limit / (1024.0 * 1024 * 1024):F1} GB)");
        info.ArgumentList.Add(csvPath);

        using Process worker = Process.Start(info) ?? throw new InvalidOperationException("Could not start the worker.");
        worker.WaitForExit();
        return worker.ExitCode;
    }

    // Memory that is free right now
    static long AvailableMemory()
    {
        try
        {
            foreach (string line in File.ReadLines("/proc/meminfo"))
                if (line.StartsWith("MemAvailable:"))
                    return long.Parse(line.Split(' ', StringSplitOptions.RemoveEmptyEntries)[1]) * 1024;
        }
        catch { }
        return GC.GetGCMemoryInfo().TotalAvailableMemoryBytes;
    }

    static int Worker(string csvPath)
    {
        string statePath = Path.ChangeExtension(csvPath, ".state.json");
        string configPath = Path.ChangeExtension(csvPath, ".config.txt");
        State state = Load(statePath);
        Config config = state.Config;

        // Ctrl+C: save the newest progress before the program closes.
        Console.CancelKeyPress += (_, _) =>
        {
            lock (Sync)
                Save(state, statePath);
            Console.WriteLine();
            Console.WriteLine($"Paused. Start the program again and choose \"{Path.GetFileName(csvPath)}\" to continue.");
        };

        if (config.MaxSecondsPerCalculation > 0)
            new Thread(() => Watchdog(state, statePath, csvPath)) { IsBackground = true }.Start();

        // Warm-up so that loading and compiling the code is not part of the first measurement.
        foreach (int algorithm in config.Algorithms)
        {
            try { Calculate(algorithm, 4, new bool[4, 4]); }
            catch { }
        }

        for (int n = config.NMin; n <= config.NMax; n++)
        {
            foreach (int algorithm in config.Algorithms)
            {
                if (state.Rows.Any(row => row.Algorithm == algorithm && row.N == n))
                    continue;
                if (state.Skipped.Contains(algorithm))
                    continue;

                RunCell(state, algorithm, n, statePath, csvPath);
            }
        }

        File.Delete(statePath);
        Console.WriteLine();
        Console.WriteLine($"Done. The results are in \"{csvPath}\" and the settings in \"{configPath}\".");
        return 0;
    }

    //Runs in the background of the worker. If the running calculation has passed the time limit, the cell is marked as skipped.
    static void Watchdog(State state, string statePath, string csvPath)
    {
        double limit = state.Config.MaxSecondsPerCalculation;
        int sleep = (int)Math.Clamp(limit * 1000 / 20, 10, 500);
        for (; ; )
        {
            Thread.Sleep(sleep);
            long start = Interlocked.Read(ref calculationStart);
            if (start == 0 || Stopwatch.GetElapsedTime(start).TotalSeconds <= limit)
                continue;

            lock (Sync)
            {
                start = Interlocked.Read(ref calculationStart);
                if (start == 0 || state.Current is not { } current || Stopwatch.GetElapsedTime(start).TotalSeconds <= limit)
                    continue;

                SkipCurrent(state, $"skipped: one calculation took more than {limit.ToString(CultureInfo.InvariantCulture)} s", statePath, csvPath);
                Environment.Exit(RestartCode);
            }
        }
    }

    // Throws away the measurements for the current n, and skips the algorithm for this and all larger n.
    static void SkipCurrent(State state, string status, string statePath, string csvPath)
    {
        Partial current = state.Current ?? throw new InvalidOperationException("No measurement is running.");
        state.Rows.Add(new Row { Algorithm = current.Algorithm, N = current.N, Count = 0, Status = status });
        state.Skipped.Add(current.Algorithm);
        state.Current = null;
        Save(state, statePath);
        WriteCsv(state, csvPath);

        Console.WriteLine(status);
        Console.WriteLine($"           {Names[current.Algorithm - 1]} will not be run for this or larger n.");
    }

    // Measures one algorithm for one n.
    static void RunCell(State state, int algorithm, int n, string statePath, string csvPath)
    {
        Config config = state.Config;
        Partial partial = state.Current is { } current && current.Algorithm == algorithm && current.N == n
            ? current
            : new Partial { Algorithm = algorithm, N = n };
        lock (Sync)
        {
            state.Current = partial;
            Save(state, statePath); // so the program knows which n crashed, if it does
        }

        Console.Write($"n = {n,3}   {Names[algorithm - 1],-8}   ");

        bool[,]? fixedInformation = config.RandomInformation ? null : config.FixedInformation(n);
        string status = "ok";
        long lastSave = Stopwatch.GetTimestamp();

        GC.Collect();
        GC.WaitForPendingFinalizers();
        GC.Collect();

        while (!IsDone(config, partial))
        {
            // The run number decides the random information, so all algorithms get the same.
            bool[,] information = fixedInformation ?? config.GenerateInformation(n, partial.Count);

            long start = Stopwatch.GetTimestamp();
            Interlocked.Exchange(ref calculationStart, start);
            try
            {
                Calculate(algorithm, n, information);
            }
            catch (OutOfMemoryException)
            {
                Interlocked.Exchange(ref calculationStart, 0);
                lock (Sync)
                    SkipCurrent(state, "skipped: out of memory", statePath, csvPath);
                Environment.Exit(RestartCode);
            }
            catch (Exception e)
            {
                status = "error: " + e.Message.Replace(',', ' ').Replace('"', '\'');
                break;
            }
            finally
            {
                Interlocked.Exchange(ref calculationStart, 0);
            }
            double seconds = Stopwatch.GetElapsedTime(start).TotalSeconds;

            lock (Sync)
            {
                partial.Add(seconds);
                if (Stopwatch.GetElapsedTime(lastSave).TotalSeconds >= 1)
                {
                    Save(state, statePath);
                    lastSave = Stopwatch.GetTimestamp();
                }
            }
        }

        Row row = partial.ToRow(status);
        lock (Sync)
        {
            state.Rows.Add(row);
            state.Current = null;
            Save(state, statePath);
            WriteCsv(state, csvPath);
        }

        Console.WriteLine(row.Count == 0
            ? status
            : $"{row.Count,8} calculations   mean {FormatTime(row.MeanSeconds),10}   total {FormatTime(row.TotalSeconds),10}" + (status == "ok" ? "" : "   " + status));
    }

    static State Load(string statePath) =>
        JsonSerializer.Deserialize<State>(File.ReadAllText(statePath), JsonOptions)
        ?? throw new InvalidDataException("Could not read the saved state.");

    static bool IsDone(Config config, Partial partial) => config.TimeMode
        ? partial.Count > 0 && partial.SumSeconds >= config.Seconds
        : partial.Count >= config.Calculations;

    static ProbabilityDistribution Calculate(int algorithm, int n, bool[,] information) => algorithm switch
    {
        1 => new NaiveAlg::Program.Naive(n, information),
        2 => new CompleteAlg::Program.Complete(n, information),
        3 => new FastAlg::Program.Fast(n, information),
        _ => throw new ArgumentOutOfRangeException(nameof(algorithm)),
    };

    static Config AskConfig()
    {
        Config config = new();

        config.NMin = (int)MyToolBox.GetNumber("Smallest number of participants n: ", (n) => n > 2);
        config.NMax = (int)MyToolBox.GetNumber("Largest number of participants n: ", (n) => n >= config.NMin);

        config.Algorithms = [.. MyToolBox.GetNumbers("Algorithms (1 = Naive, 2 = Complete, 3 = Fast), e.g. \"1, 3\": ", (a) => a >= 1 && a <= 3).Select(a => (int)a).Distinct()];

        long mode = MyToolBox.GetNumber("Mode (1 = time X calculations, 2 = count calculations in about X seconds): ", (m) => m == 1 || m == 2);
        config.TimeMode = mode == 2;
        if (config.TimeMode)
            config.Seconds = MyToolBox.GetDecimal("Seconds per n and algorithm: ", (s) => s > 0);
        else
            config.Calculations = MyToolBox.GetNumber("Calculations per n and algorithm: ", (c) => c > 0);

        config.RandomInformation = MyToolBox.GetBool("Use random information? (Y = random, N = fixed): ");
        if (config.RandomInformation)
        {
            config.KnownDrawPercent = MyToolBox.GetDecimal("Probability in % that you know who a given person drew: ", (p) => p >= 0 && p <= 100);
            config.PairPercent = MyToolBox.GetDecimal("Probability in % (once per person) that you know a random pair where alpha did NOT draw beta: ", (p) => p >= 0 && p <= 100);
            config.Seed = Random.Shared.Next();
        }
        else
        {
            int max = config.NMax;
            bool Valid(int alpha, int beta) => alpha != beta && alpha >= 0 && beta >= 0 && alpha < max && beta < max && !config.FixedPairs.Any(p => p[0] == alpha && p[1] == beta);

            (int alpha, int beta)? pos = MyToolBox.GetPos("Please enter any pairs where i did NOT draw j, format \"i,j\" (Leave empty to break): ", Valid);
            while (pos != null)
            {
                config.FixedPairs.Add([pos.Value.alpha, pos.Value.beta]);
                pos = MyToolBox.GetPos("Please enter more pairs (Leave empty to break): ", Valid);
            }
        }

        config.MaxMemoryGB = MyToolBox.GetDecimal("Memory limit in GB for the measurements (0 = automatic, half of the free memory): ", (m) => m >= 0);
        config.MaxSecondsPerCalculation = MyToolBox.GetDecimal("Time limit in seconds for one calculation, e.g. 300 = 5 minutes (0 = no limit). If it is passed, the algorithm is skipped for that n and all larger n: ", (s) => s >= 0);

        Console.WriteLine();
        Console.WriteLine(config.Describe());
        return config;
    }

    static void Save(State state, string path)
    {
        string temp = path + ".tmp";
        File.WriteAllText(temp, JsonSerializer.Serialize(state, JsonOptions));
        File.Move(temp, path, true);
    }

    static void WriteCsv(State state, string path)
    {
        StringBuilder sb = new();
        sb.AppendLine("algorithm,n,calculations,total_ms,mean_ms,min_ms,max_ms,stddev_ms,status");

        List<int> order = state.Config.Algorithms;
        foreach (Row row in state.Rows.OrderBy(r => r.N).ThenBy(r => order.IndexOf(r.Algorithm)))
        {
            string Ms(double seconds) => row.Count == 0 ? "" : (seconds * 1000).ToString("F6", CultureInfo.InvariantCulture);
            sb.AppendLine(string.Join(",",
                Names[row.Algorithm - 1], row.N, row.Count,
                Ms(row.TotalSeconds), Ms(row.MeanSeconds), Ms(row.MinSeconds), Ms(row.MaxSeconds), Ms(row.StdDevSeconds),
                row.Status));
        }

        string temp = path + ".tmp";
        File.WriteAllText(temp, sb.ToString());
        File.Move(temp, path, true);
    }

    static string FormatTime(double seconds) => seconds switch
    {
        < 1e-3 => $"{seconds * 1e6:F1} µs",
        < 1 => $"{seconds * 1e3:F2} ms",
        _ => $"{seconds:F2} s",
    };

    public class Config
    {
        public int NMin { get; set; }
        public int NMax { get; set; }
        public List<int> Algorithms { get; set; } = [];
        public bool TimeMode { get; set; }
        public long Calculations { get; set; }
        public double Seconds { get; set; }
        public bool RandomInformation { get; set; }
        public List<int[]> FixedPairs { get; set; } = [];
        public double KnownDrawPercent { get; set; }
        public double PairPercent { get; set; }
        public int Seed { get; set; }
        public double MaxSecondsPerCalculation { get; set; }
        public double MaxMemoryGB { get; set; }

        // The fixed pairs where both persons exist for this n.
        public bool[,] FixedInformation(int n)
        {
            bool[,] information = new bool[n, n];
            foreach (int[] pair in FixedPairs)
                if (pair[0] < n && pair[1] < n)
                    information[pair[0], pair[1]] = true;
            return information;
        }

        public bool[,] GenerateInformation(int n, long run)
        {
            Random random = new(unchecked((int)(Seed * 1_000_003L + n * 10_007L + run * 7_919L)));
            int[] drawn = Draw(n, random);
            bool[,] information = new bool[n, n];

            for (int alpha = 0; alpha < n; alpha++)
                if (random.NextDouble() * 100 < KnownDrawPercent)
                    for (int beta = 0; beta < n; beta++)
                        if (beta != alpha && beta != drawn[alpha])
                            information[alpha, beta] = true;

            for (int i = 0; i < n; i++)
            {
                if (random.NextDouble() * 100 >= PairPercent)
                    continue;
                int alpha = random.Next(n);
                int beta;
                do
                    beta = random.Next(n);
                while (beta == alpha || beta == drawn[alpha]);
                information[alpha, beta] = true;
            }
            return information;
        }

        // A real secret santa drawing, starts over if fails.
        static int[] Draw(int n, Random random)
        {
            int[] drawn = new int[n];
            for (; ; )
            {
                List<int> bowl = [.. Enumerable.Range(0, n)];
                bool success = true;
                for (int k = 0; k < n; k++)
                {
                    List<int> options = bowl.Where(name => name != k).ToList();
                    if (options.Count == 0)
                    {
                        success = false;
                        break;
                    }
                    drawn[k] = options[random.Next(options.Count)];
                    bowl.Remove(drawn[k]);
                }
                if (success)
                    return drawn;
            }
        }

        public string Describe()
        {
            StringBuilder sb = new();
            sb.AppendLine($"n: {NMin} to {NMax}");
            sb.AppendLine("Algorithms: " + string.Join(", ", Algorithms.Select(a => $"{a} ({Names[a - 1]})")));
            sb.AppendLine(TimeMode
                ? $"Mode: count calculations in about {Seconds.ToString(CultureInfo.InvariantCulture)} s per n and algorithm"
                : $"Mode: time {Calculations} calculations per n and algorithm");
            if (RandomInformation)
                sb.AppendLine($"Information: random, known draw {KnownDrawPercent.ToString(CultureInfo.InvariantCulture)} %, "
                    + $"pair {PairPercent.ToString(CultureInfo.InvariantCulture)} %, seed {Seed}");
            else
                sb.AppendLine("Information: fixed, " + (FixedPairs.Count == 0
                    ? "none"
                    : "alpha did NOT draw beta: " + string.Join("  ", FixedPairs.Select(p => $"{p[0]},{p[1]}"))));
            sb.AppendLine("Memory limit: " + (MaxMemoryGB > 0 ? $"{MaxMemoryGB.ToString(CultureInfo.InvariantCulture)} GB" : "automatic (half of the free memory)"));
            sb.Append("Time limit per calculation: " + (MaxSecondsPerCalculation > 0 ? $"{MaxSecondsPerCalculation.ToString(CultureInfo.InvariantCulture)} s" : "none"));
            return sb.ToString();
        }
    }

    // A measurement that is not finished yet.
    public class Partial
    {
        public int Algorithm { get; set; }
        public int N { get; set; }
        public long Count { get; set; }
        public double SumSeconds { get; set; }
        public double SumSquares { get; set; }
        public double MinSeconds { get; set; } = double.MaxValue;
        public double MaxSeconds { get; set; }

        public void Add(double seconds)
        {
            Count++;
            SumSeconds += seconds;
            SumSquares += seconds * seconds;
            MinSeconds = Math.Min(MinSeconds, seconds);
            MaxSeconds = Math.Max(MaxSeconds, seconds);
        }

        public Row ToRow(string status)
        {
            double mean = Count == 0 ? 0 : SumSeconds / Count;
            double variance = Count < 2 ? 0 : Math.Max(0, (SumSquares - Count * mean * mean) / (Count - 1));
            return new Row
            {
                Algorithm = Algorithm,
                N = N,
                Count = Count,
                TotalSeconds = SumSeconds,
                MeanSeconds = mean,
                MinSeconds = Count == 0 ? 0 : MinSeconds,
                MaxSeconds = MaxSeconds,
                StdDevSeconds = Math.Sqrt(variance),
                Status = status,
            };
        }
    }

    public class Row
    {
        public int Algorithm { get; set; }
        public int N { get; set; }
        public long Count { get; set; }
        public double TotalSeconds { get; set; }
        public double MeanSeconds { get; set; }
        public double MinSeconds { get; set; }
        public double MaxSeconds { get; set; }
        public double StdDevSeconds { get; set; }
        public string Status { get; set; } = "ok";
    }

    public class State
    {
        public Config Config { get; set; } = new();
        public List<Row> Rows { get; set; } = [];
        public List<int> Skipped { get; set; } = [];
        public Partial? Current { get; set; }
    }
}
